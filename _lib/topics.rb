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
# O índice de BIPs em /topics/ usa os aliases "BIP <número>" dos tópicos e o título e a camada
# de cada BIP em _data/bips.json, uma cópia da tabela do repositório bitcoin/bips.
#
# O GitHub Pages (build legado) não roda plugins próprios, então os dados são gerados aqui e
# versionados. Rode `make topics` depois de criar ou editar um post ou um tópico.
#
# Uso: bundle exec ruby _lib/topics.rb [--report] [--unmatched] [--update-bips]
#   --report       lista cada item que casou com cada tópico, para revisar aliases;
#   --unmatched    lista os itens que não casaram com nenhum tópico;
#   --update-bips  baixa de novo a tabela de BIPs para _data/bips.json.

require "jekyll"
require "json"
require "net/http"

module Topics
  LETTER = "\\p{L}_"
  WORD = "\\p{L}\\p{N}_"

  # Seções que não são discussão: aparecem em todo post e casariam com tudo.
  IGNORED_SECTIONS = /\A\s*(avisos|agradecimentos)\s*\z/i

  BIP_ALIAS = /\ABIP[\s-]*0*(\d+)\z/i
  BIP_MENTION = /(?<![\p{L}\p{N}_])BIP[\s-]?0*(\d+)(?!\d)/i
  BIPS_README = "https://raw.githubusercontent.com/bitcoin/bips/master/README.mediawiki"

  # Camadas da tabela do repositório de BIPs, na ordem do índice. BIPs sem camada usam o tipo.
  BIP_LAYERS = {
    "Consensus (soft fork)" => "Consenso (soft fork)",
    "Consensus (hard fork)" => "Consenso (hard fork)",
    "Peer Services" => "Rede P2P",
    "Applications" => "Aplicações",
    "API/RPC" => "API/RPC",
    "Process" => "Processo",
    "Informational" => "Informativos",
  }.freeze

  # Número => { title, layer, file } a partir do README.mediawiki do bitcoin/bips.
  def self.parse_bips(readme)
    readme.split(/\n\|-[^\n]*\n/).filter_map do |row|
      m = row.match(/\A\| \[\[(bip-0*(\d+)\.\w+)\|\d+\]\]\n\|\s*([^\n]*)\n\|\s*([^\n]*)\n\|[^\n]*\n\|\s*([^\n]*)\n/)
      next unless m

      layer = m[3].strip.empty? ? m[5].strip : m[3].strip
      [m[2], { "title" => m[4].strip, "layer" => layer, "file" => m[1] }]
    end.to_h
  end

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

    def update_bips
      bips = Topics.parse_bips(Net::HTTP.get(URI(BIPS_README)).force_encoding("UTF-8"))
      abort "Não consegui ler a tabela de BIPs em #{BIPS_README}" if bips.size < 100
      write_json("_data/bips.json", bips.sort_by { |n, _| n.to_i }.to_h)
      puts "#{bips.size} BIPs em _data/bips.json"
    end

    def run(report: false, unmatched: false)
      by_slug = topics.to_h { |t| [t[:slug], t] }
      bip_items = Hash.new { |h, k| h[k] = {} } # número => { post => [html] }, posts em ordem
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
          plain_text(paragraph).scan(BIP_MENTION).flatten.uniq.each do |n|
            (bip_items[n][post] ||= []) << original
          end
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

      write_json("_data/topic_index.json", index(discussions).merge(bip_index(bip_items)))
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
      return el.value.to_s if %i[text codespan].include?(el.type)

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

    # BIPs citados nos posts. Cada um ganha uma página em /bips/<número> com os itens dos
    # encontros que o citam, como um tópico; o índice os agrupa pela camada do repositório.
    # As páginas precisam de um arquivo em _bips/, então esses arquivos também são gerados.
    def bip_index(bip_items)
      path = File.join(@source, "_data/bips.json")
      abort "Falta _data/bips.json: rode com --update-bips" unless File.exist?(path)
      bips = JSON.parse(File.read(path))
      topics_by_bip = Hash.new { |h, k| h[k] = [] }
      topics.each do |t|
        (t[:aliases] + t[:case_sensitive_aliases]).each do |a|
          m = a.strip.match(BIP_ALIAS)
          topics_by_bip[m[1]] |= [t[:slug]] if m
        end
      end

      unknown = bip_items.keys - bips.keys
      warn "BIPs citados que não estão em _data/bips.json: #{unknown.sort_by(&:to_i).join(", ")}" unless unknown.empty?
      untopiced = (bip_items.keys & bips.keys) - topics_by_bip.keys
      warn "BIPs citados sem tópico: #{untopiced.sort_by(&:to_i).join(", ")}" unless untopiced.empty?

      listed = (bip_items.keys & bips.keys).sort_by(&:to_i)
      layer_names = BIP_LAYERS.to_h { |layer, name| [layer, name] }
      pages = listed.to_h do |n|
        name = layer_names.fetch(bips[n]["layer"], bips[n]["layer"])
        discussions = bip_items[n].map do |post, items|
          { "title" => post.data["title"], "url" => post.url,
            "date" => post.date.strftime("%Y-%m-%d"), "items" => items.uniq }
        end
        [n, { "title" => "BIP#{n}: #{bips[n]["title"]}", "url" => "/bips/#{n}", "layer" => name,
              "layer_id" => "bips-#{Jekyll::Utils.slugify(name)}",
              "spec" => "https://github.com/bitcoin/bips/blob/master/#{bips[n]["file"]}",
              "topics" => topics_by_bip[n], "discussions" => discussions }]
      end
      write_bip_stubs(pages)

      layers = BIP_LAYERS.filter_map do |layer, name|
        rows = listed.select { |n| bips[n]["layer"] == layer }
        next if rows.empty?

        { "name" => name, "id" => "bips-#{Jekyll::Utils.slugify(name)}", "bips" => rows }
      end
      { "bip_layers" => layers, "bips" => pages }
    end

    # Um arquivo por BIP citado em _bips/, só com o número; o resto vem de topic_index.json.
    def write_bip_stubs(pages)
      dir = File.join(@source, "_bips")
      FileUtils.mkdir_p(dir)
      Dir[File.join(dir, "*.md")].each { |f| File.delete(f) unless pages.key?(File.basename(f, ".md")) }
      pages.each do |n, page|
        File.write(File.join(dir, "#{n}.md"), <<~MD)
          ---
          # Gerado por _lib/topics.rb a partir dos posts. Não edite: rode `make topics`.
          number: "#{n}"
          title: #{page["title"].to_json}
          ---
        MD
      end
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

if $PROGRAM_NAME == __FILE__
  generator = Topics::Generator.new(File.expand_path("..", __dir__))
  generator.update_bips if ARGV.include?("--update-bips")
  generator.run(report: ARGV.include?("--report"), unmatched: ARGV.include?("--unmatched"))
end
