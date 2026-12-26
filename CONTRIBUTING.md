# Contribute to parz

Install Ruby 3.4 or later. Then install the dependencies, and run the tests and RuboCop.

```sh
bundle install
bundle exec rake
```

Run the command from the checkout with `bundle exec exe/parz`.

## Change how figures look

`test/golden/` holds the image of every figure in `test/figures/`, and `examples/images/` holds those of `examples/`. A test fails when an image differs.

After a change on purpose, write the images again and review the difference.

```sh
UPDATE_GOLDEN=1 bundle exec rake test
git diff
```

Colors, sizes, and fonts belong in [`theme.rb`](lib/parz/theme.rb) and nowhere else.

## Change the DSL

Update the [guide for AI assistants](lib/parz/guide.md) and the pages in [`docs/`](docs/). The tests run every example in them.

## Add an example

Add a file to [`examples/`](examples/). Start it with a comment that holds a title, an empty line, and a description. Then run `UPDATE_GOLDEN=1 bundle exec rake test` to write its images and the list in `examples/README.md`.

## Preview the documentation

```sh
bundle exec ruby site/build.rb _site
open _site/index.html
```

Search works only over HTTP, so use a local web server to try it. The [Pages workflow](.github/workflows/pages.yml) publishes the site from `main`.
