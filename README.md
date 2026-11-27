# bitdevs.bsb.br

Simple Jekyll site for hosting all of the links from meetups past and future.

## Development

You'll need [Ruby & Jekyll](https://jekyllrb.com/docs/installation/) to run the
site locally. Once they're setup:

* Clone the repository and go into the directory
* Run `bundle install`
* Run `jekyll serve`
* Go to http://localhost:4000

## Making a Post

To make a new post, make a new file in `_posts/` with a title of
`YYYY-MM-DD-title-goes-here`. At the top of the file you'll want to provide the
following information:

```md
---
layout: post # Always post
type: socratic # or whitepaper for a whitepaper series
title: "Name of the Post"
meetup: https://www.meetup.com/BitDevsNYC/events/[event id here]/
---
```

After that, it's just simple markdown. The site will auto-generate the rest.
Run `make topics` afterwards so the post shows up on its topics (see below).

## Topics

`/topics/` is a knowledge base in the spirit of [Optech's topics](https://bitcoinops.org/en/topics/),
adapted from [Floripa BitDevs](https://github.com/lorenzolfm/floripabitdevs/pull/45). Each topic is a
file in `_topics/` whose name is the topic's URL (`_topics/silent-payments.md` is
`/topics/silent-payments`):

```md
---
title: "Silent Payments (BIP352)"
categories: ["Carteiras", "Privacidade"]
aliases: ["silent payment", "BIP 352", "Silentium"]
case_sensitive_aliases: ["SP"] # optional, for words that are ambiguous in lowercase
see_also: ["light-clients", "payjoin"] # optional, other topic file names
---

A short description of the topic.
```

Posts are never tagged by hand. Wherever an alias appears in a post, the post links to the topic
and the topic page lists that item. A topic named inside a link gets a `#tag` after the item, since
links can't nest. Items in the "Avisos" and "Agradecimentos" sections and headings are ignored.

Aliases match case-insensitively on whole words. Spaces and hyphens in an alias match a space, a
hyphen or nothing (`BIP 324` matches `BIP324` and `BIP-324`), and aliases ending in a letter also
match their plural. When aliases overlap the longest wins, so `Taproot Asset` doesn't also count
as `Taproot`.

GitHub Pages doesn't run custom plugins, so the matching runs in `_lib/topics.rb`, which writes
`_data/topic_index.json` (the topic pages) and `_data/topic_tags.json` (the links in posts). Commit
both. **Run `make topics` after adding or editing a post or a topic**, otherwise the new post won't
show up on the topic pages.

BIPs aren't a category: like in Optech, each BIP number is an alias of the topic it's about
(`BIP 352` in `silent-payments.md`). `/topics/` also lists every BIP cited in the posts, grouped by
the layer the [BIPs repository](https://github.com/bitcoin/bips) gives it (consensus, P2P,
applications...), with titles from `_data/bips.json`. Each cited BIP gets a page at `/bips/<number>`
listing the meetups that cited it; `make topics` writes the files in `_bips/`, so don't edit them. Refresh that table with
`bundle exec ruby _lib/topics.rb --update-bips` when new BIPs are cited.

To review aliases, `bundle exec ruby _lib/topics.rb --report` lists
every item each topic matched and `--unmatched` lists the items that matched none.

## Changing Site Data

All site configurations are either contained in `_config.yml` or
`_data/settings.yml`. Some data is duplicated between the two due to the way
Jekyll injects variables, so be sure to update both.

## Attributions

Thanks to [LeNPaul](https://github.com/LeNPaul/jekyll-starter-kit) for the
Jekyll starter kit this was forked from.
