all: build

# Regenerates the topic data in _data/ from _topics/ and _posts/. Run after adding a post.
topics:
	bundle exec ruby _lib/topics.rb

preview: topics
	bundle exec jekyll clean
	bundle exec jekyll serve --future --drafts --unpublished --incremental

build: topics
	bundle exec jekyll clean
	bundle exec jekyll build --future --drafts --unpublished
