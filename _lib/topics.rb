# frozen_string_literal: true

# Gera os dados da página de tópicos (/topics/).
#
# Cada tópico é um arquivo em _topics/ com aliases. Este script procura os aliases nos posts e
# escreve:
#
# * _data/topic_index.json: categorias e, para cada tópico, os itens de cada encontro que o
#   mencionam (usado por topics.html e _layouts/topic.html);
# * _data/topic_tags.json: para cada post, os trechos de HTML a trocar para que o post aponte
#   para os tópicos que menciona (usado por _layouts/post.html).
#
# O GitHub Pages (build legado) não roda plugins próprios, então os dados são gerados aqui e
# versionados. Rode `make topics` depois de criar ou editar um post ou um tópico.
#
# Uso: bundle exec ruby _lib/topics.rb [--report] [--unmatched]
#   --report     lista cada item que casou com cada tópico, para revisar aliases;
#   --unmatched  lista os itens que não casaram com nenhum tópico.

require "jekyll"
require "json"

module Topics
  LETTER = "\\p{L}_"
  WORD = "\\p{L}\\p{N}_"

  # Seções que não são discussão: aparecem em todo post e casariam com tudo.
  IGNORED_SECTIONS = /\A\s*(avisos|agradecimentos)\s*\z/i

  # Espaços e hífens num alias casam com espaço, hífen ou nada ("BIP 324" casa com "BIP324" e
  # "BIP-324"). Aliases que terminam em letra também casam com o plural ("covenants") e podem
  # encostar num dígito ("testnet4", "BitVM3"); os que terminam em dígito não, para que "BIP 3"
  # não case com "BIP 340".
  def self.alias_regexp(text, case_sensitive)
    text = text.strip
    body = text.split(/[\s-]+/).map { |part| Regexp.escape(part) }.join("[\\s-]?")
    before = text.match?(/\A\p{L}/) ? LETTER : WORD
    ends_in_letter = text.match?(/\p{L}\z/)
    after = ends_in_letter ? LETTER : WORD
    plural = ends_in_letter ? "s?" : ""
    Regexp.new("(?<![#{before}])#{body}#{plural}(?![#{after}])", case_sensitive ? nil : Regexp::IGNORECASE)
  end

  class Matcher
    def initialize(topics)
      @patterns = topics.flat_map do |topic|
        topic[:aliases].map { |a| [topic[:slug], Topics.alias_regexp(a, false)] } +
          topic[:case_sensitive_aliases].map { |a| [topic[:slug], Topics.alias_regexp(a, true)] }
      end
    end

    # Trechos de `text` que nomeiam um tópico, sem sobreposição, como [{start, end, slugs}].
    # Onde aliases se sobrepõem, vence o mais longo ("Taproot Assets" não conta como "Taproot").
    def find(text)
      hits = []
      @patterns.each do |slug, regexp|
        text.scan(regexp) do
          m = Regexp.last_match
          hits << { start: m.begin(0), end: m.end(0), slug: slug }
        end
      end
      hits.sort_by! { |h| [h[:start], -h[:end]] }

      spans = []
      hits.each do |hit|
        last = spans.last
        if last && last[:start] == hit[:start] && last[:end] == hit[:end]
          last[:slugs] << hit[:slug] unless last[:slugs].include?(hit[:slug])
        elsif last.nil? || hit[:start] >= last[:end]
          spans << { start: hit[:start], end: hit[:end], slugs: [hit[:slug]] }
        end
      end
      spans
    end
  end

  class Generator
    def initialize(source)
      @source = source
      @site = Jekyll::Site.new(Jekyll.configuration("source" => source, "quiet" => true))
      @site.read
      converter = @site.find_converter_instance(Jekyll::Converters::Markdown)
      converter.setup
      @converter = converter
      @kramdown_options = converter.instance_variable_get(:@parser).instance_variable_get(:@config)
    end

    def topics
      @topics ||= begin
        docs = @site.collections.fetch("topics").docs
        list = docs.map do |doc|
          data = doc.data
          slug = doc.basename_without_ext
          aliases = Array(data["aliases"])
          case_sensitive = Array(data["case_sensitive_aliases"])
          if data["title"].to_s.empty? || Array(data["categories"]).empty? || (aliases + case_sensitive).empty?
            abort "#{doc.relative_path} precisa de title, categories e aliases"
          end
          { slug: slug, title: data["title"], url: "/topics/#{slug}", categories: Array(data["categories"]),
            aliases: aliases, case_sensitive_aliases: case_sensitive, see_also: Array(data["see_also"]) }
        end
        slugs = list.map { |t| t[:slug] }
        list.each do |t|
          (t[:see_also] - slugs).each { |s| abort "_topics/#{t[:slug]}.md: see_also desconhecido \"#{s}\"" }
        end
        list
      end
    end

    def run(report: false, unmatched: false)
      by_slug = topics.to_h { |t| [t[:slug], t] }
      matcher = Matcher.new(topics)
      discussions = Hash.new { |h, k| h[k] = [] }
      tags = {}
      misses = []
      orphans = []

      posts = @site.posts.docs.sort_by(&:date).reverse
      posts.each do |post|
        full_html = @converter.convert(post.content)
        items_by_slug = Hash.new { |h, k| h[k] = [] }
        swaps = {}

        each_item(post.content) do |paragraph, doc|
          original = inline_html(paragraph, doc)
          slugs = link_topics(paragraph, matcher, by_slug)
          if slugs.empty?
            orphans << "#{post.data["title"].sub("Seminário Socrático ", "#")}: #{original.gsub(/<[^>]+>/, "")[0, 140]}"
            next
          end

          slugs.each { |slug| items_by_slug[slug] << original unless items_by_slug[slug].include?(original) }
          tagged = inline_html(paragraph, doc)
          needle = ["<li>%s</li>", "<li>%s\n", "<p>%s</p>"].find { |f| full_html.include?(format(f, original)) }
          if needle
            swaps[format(needle, original)] = format(needle, tagged)
          else
            misses << "#{post.relative_path}: #{original[0, 80]}"
          end
        end

        items_by_slug.each do |slug, items|
          discussions[slug] << { "title" => post.data["title"], "url" => post.url,
                                 "date" => post.date.strftime("%Y-%m-%d"), "items" => items }
        end
        tags[post.relative_path] = swaps.to_a unless swaps.empty?
      end

      write_json("_data/topic_index.json", index(discussions))
      write_json("_data/topic_tags.json", tags)
      warn "Itens não encontrados no HTML do post (sem tag):\n  #{misses.join("\n  ")}" unless misses.empty?
      print_report(discussions) if report
      puts "\n== Sem tópico (#{orphans.size})", orphans.map { |o| "  #{o}" } if unmatched
      unused = topics.map { |t| t[:slug] } - discussions.keys
      warn "Tópicos sem nenhuma menção: #{unused.join(", ")}" unless unused.empty?
      puts "#{topics.size} tópicos, #{discussions.values.sum { |d| d.sum { |x| x["items"].size } }} menções em #{posts.size} posts"
    end

    private

    # Cada parágrafo ou item de lista fora dos títulos e das seções ignoradas.
    def each_item(markdown, &block)
      doc = Kramdown::Document.new(markdown, @kramdown_options)
      section = nil
      doc.root.children.each do |el|
        if el.type == :header
          section = plain_text(el) if el.options[:level] <= 2
          next
        end
        next if section&.match?(IGNORED_SECTIONS)

        walk_blocks(el, doc, &block)
      end
    end

    def walk_blocks(el, doc, &block)
      case el.type
      when :p then yield el, doc
      when :header then nil
      else el.children.each { |child| walk_blocks(child, doc, &block) }
      end
    end

    def plain_text(el)
      return el.value.to_s if el.type == :text

      el.children.map { |c| plain_text(c) }.join
    end

    def inline_html(paragraph, doc)
      root = Kramdown::Element.new(:root, nil, nil, doc.root.options.dup)
      root.children = paragraph.children
      Kramdown::Converter::Html.convert(root, doc.options).first.strip
    end

    def link?(el)
      el.type == :a || (el.type == :html_element && el.value.to_s.casecmp?("a"))
    end

    # Liga a primeira menção de cada tópico num texto fora de link; tópicos citados dentro de
    # um link (o caso comum: "* [Silent Payments em light clients](...)") ganham uma tag no fim
    # do item, já que links não se aninham. Altera `paragraph` e devolve os slugs mencionados.
    def link_topics(paragraph, matcher, by_slug)
      linked = []
      tagged = []

      rewrite = lambda do |parent, in_link|
        parent.children = parent.children.flat_map do |child|
          # Código (`OP_CAT`) não pode ganhar link dentro, então vira tag.
          if child.type == :codespan
            matcher.find(child.value.to_s).each { |s| tagged.concat(s[:slugs]) }
            next [child]
          end
          if child.type != :text
            rewrite.call(child, in_link || link?(child)) unless child.children.empty?
            next [child]
          end

          spans = matcher.find(child.value)
          if in_link
            spans.each { |s| tagged.concat(s[:slugs]) }
            next [child]
          end

          out = []
          position = 0
          spans.each do |span|
            slug, *others = span[:slugs]
            tagged.concat(others)
            next if linked.include?(slug)

            linked << slug
            out << Kramdown::Element.new(:text, child.value[position...span[:start]]) if span[:start] > position
            out << topic_link(by_slug[slug], child.value[span[:start]...span[:end]], "Topic-link")
            position = span[:end]
          end
          out << Kramdown::Element.new(:text, child.value[position..]) if position < child.value.length
          out
        end
      end
      rewrite.call(paragraph, false)

      tags = tagged.uniq - linked
      unless tags.empty?
        paragraph.children << Kramdown::Element.new(:text, " ")
        paragraph.children << Kramdown::Element.new(:raw, '<span class="Topic-tags">', nil, type: ["html"])
        tags.each_with_index do |slug, i|
          paragraph.children << Kramdown::Element.new(:text, " ") if i.positive?
          paragraph.children << topic_link(by_slug[slug], "##{slug}", "Topic-tag")
        end
        paragraph.children << Kramdown::Element.new(:raw, "</span>", nil, type: ["html"])
      end
      (linked + tags).uniq
    end

    def topic_link(topic, text, klass)
      link = Kramdown::Element.new(:a, nil, { "href" => topic[:url], "class" => klass, "title" => topic[:title] })
      link.children << Kramdown::Element.new(:text, text)
      link
    end

    def index(discussions)
      sort_key = ->(s) { s.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase }
      names = topics.flat_map { |t| t[:categories] }.uniq.sort_by(&sort_key)
      {
        "categories" => names.map do |name|
          members = topics.select { |t| t[:categories].include?(name) }.sort_by { |t| sort_key.call(t[:title]) }
          { "name" => name, "id" => Jekyll::Utils.slugify(name), "topics" => members.map { |t| t[:slug] } }
        end,
        "topics" => topics.sort_by { |t| t[:slug] }.to_h do |t|
          [t[:slug], { "title" => t[:title], "url" => t[:url], "discussions" => discussions.fetch(t[:slug], []) }]
        end,
      }
    end

    def write_json(path, data)
      File.write(File.join(@source, path), "#{JSON.pretty_generate(data)}\n")
    end

    def print_report(discussions)
      discussions.sort.each do |slug, list|
        puts "\n== #{slug} (#{list.size} encontros)"
        list.each do |d|
          d["items"].each { |html| puts "  #{d["title"].sub("Seminário Socrático ", "#")}: #{html.gsub(/<[^>]+>/, "")[0, 140]}" }
        end
      end
    end
  end
end

Topics::Generator.new(File.expand_path("..", __dir__)).run(report: ARGV.include?("--report"), unmatched: ARGV.include?("--unmatched")) if $PROGRAM_NAME == __FILE__
