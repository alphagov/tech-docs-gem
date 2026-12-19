# Tech docs gem

This repo contains the Ruby gem that distributes the [Tech Docs Template][tdt-template]. The Tech Docs Template is
a [middleman template][mmt] that
you can use to build technical documentation using a GOV.UK style.

To find out more about setting up and managing content for a website using this template, see
the [Tech Docs Template documentation][tdt-docs].

## Contributing

Everybody who uses this project is encouraged to contribute.

Find out how to [contribute](https://alphagov.github.io/tech-docs-gem/support/#contribute).

## Rake tasks

This gem contains `Rake` tasks that you can use to run the linter against your middleman build. To list the available
jobs you can run the command:

```shell
bundle exec tech_docs_jobs -T
```

### Tech-docs-linter

The `tech-docs-linter` is a set of `Vale` linting rules which can help you check your content meets the gov.uk style
guide. To find out more about the linter visit the [GitHub repository](https://github.com/alphagov/tech-docs-linter).
`Vale` is designed to evaluate written content, and does not recommend auto-fixing. You should review the output report
and manually resolve alerts where appropriate.

The `vale:lint` task returns a 0 exit code unless there is an `Exception`.  This allows you to run the linter without interrupting your `CI/CD workflows`.

You can run the linting task from your project root with the command:

```shell
bundle exec tech_docs_jobs lint:vale
```

The linting job can take the following optional parameters:

| Name          | Definition                                                                                  | Default   |
|---------------|---------------------------------------------------------------------------------------------|-----------|
| `target`      | Directory of your middleman build, relative to the root of your project.                    | './build' |
| `clean_build` | If true runs `bundle exec middleman build` to create a clean build.                         | 'true'    |
| `full_output` | If true the full report is printed to the console, otherwise only the summary is displayed. | 'true'    |


If running the linter causes timeouts or crashes, you can use `bundle exec tech_docs_jobs lint:debug`.  You should use this locally, not as part of a pipeline.

## GOV.UK frontend

This gem uses [GOV.UK Frontend](https://github.com/alphagov/govuk-frontend), part of
the [GOV.UK Design System](https://design-system.service.gov.uk/).

This gem can also use [GOV.UK Design System nunjucks components](https://design-system.service.gov.uk/components/). It
is recommended that you use these as they are user researched and accessibility tested. An example using the
`govukButton` component is available in the [example site in this gem](spec/example/source/index.html.md.erb).

We use `npm` to download the govuk-frontend package. To update to a new version, change the version in
the [package.json file](package.json) and run `npm update`.

### Installing the npm packages

In a checkout of this repository the npm packages are not installed by Bundler. The `spec`, `lint` and `jasmine` Rake tasks install them for you, and `rake build` installs the production packages before building the gem. Run `npm ci` yourself before using the checkout any other way, for example `bundle exec rspec` or previewing the documentation of a site that uses it.

If your Gemfile uses this gem through `git:` or `path:`, run this after `bundle install`, both locally and in CI:

```shell
cd "$(bundle show govuk_tech_docs)" && npm ci --omit=dev
```

Always build the released gem with `rake build`. `gem build` on its own packages whatever is in `node_modules` at the time.

## Table of contents helper functions

With `Middleman` you can apply layouts to group pages and customise sites. This gem has the following additional helper
functions to manage the table of contents (ToC):

- `single_page_table_of_contents` to create a ToC from the headings on the current page
- `multi_page_table_of_contents` to create a ToC for a group of pages, opened at the current page

### Single page table of contents

The `single_page_table_of_contents` helper has the following parameters:

| Parameter   | Description                                                                            | 
|-------------|----------------------------------------------------------------------------------------|
| `html`      | The html of the current page.                                                          | 
| `url`       | Optional parameter used to override the url of the page heading. Defaults to `""`.     | 
| `max_level` | Optional parameter used to set the depth of the table of contents.  Defaults to `nil`. |  

Below is an example of using `single_page_table_of_contents` in a layout file:

```
<%
wrap_layout :core do
  content_for :sidebar do
      <%= single_page_table_of_contents(html, max_level: 2) %>
  end
end
%>
```

This example will create a ToC containing the current page title, and nested headings to a depth of 2.

### Multi page table of contents

The `multi_page_table_of_contents`  has the following parameters:

| Parameter                 | Description                                                                                                                                                         |
|---------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `resources`               | An array of middleman site resources for the pages to be included in the ToC.                                                                                       |
| `current_page`            | The resource object found in the [middleman current_page](https://www.rubydoc.info/gems/middleman-core/Middleman/TemplateContext#current_resource-instance_method). |
| `config`                  | Site settings defined in `/config/tech-docs.yaml`.                                                                                                                  |
| `current_page_html`       | Optional html of the current page.  Defaults to `nil`.                                                                                                              |
| `include_child_resources` | Optional setting used to include child resources when creating a ToC.  Defaults to `true`.                                                                          |

Below is an example of using `multi_page_table_of_contents` in a layout file:

```
<%
wrap_layout :core do
  content_for :sidebar do
      <%= multi_page_table_of_contents(sitemap.resources, current_page, config, yield, include_child_resources: true) %>
  end
end
%>
```

This example will create a ToC containing the page title of each resource, as a heading. Each heading can be expanded to
show nested headings to the depth defined in the site config. If `include_child_resources` is set to `true`, child
resources will also be included.

## Developing locally

There are 2 ways to develop with this gem. You can see your changes on either:

- your own Tech Docs Template website
- the documentation in this repository

### Use your own Tech Docs Template website

To see how your changes to the gem affect your website, point your website's Gemfile to your local checkout:

```rb
gem 'govuk_tech_docs', path: '../tech-docs-gem'
```

To preview your documentation changes locally, see
the [Tech Docs Template documentation on previewing your documentation](https://alphagov.github.io/tech-docs-gem/create_project/preview/#preview-your-documentation).

If you experience [the FFI gem issue for Mojave users](https://github.com/alphagov/tech-docs-gem/issues/254), you should
refer to this [list of possible fixes](#issue-with-ffi-on-osx-mohave).

### Use the documentation in this repo

To start the documentation in this repo, run:

```sh
cd documentation
bundle install
bundle exec middleman server
```

See your website on `http://localhost:4567` in your browser.

If you experience [the FFI gem issue for Mojave users](https://github.com/alphagov/tech-docs-gem/issues/254), you should
refer to this [list of possible fixes](#issue-with-ffi-on-osx-mohave).

For more information on previewing your documentation locally, see
the [Tech Docs template documentation on previewing your documentation](https://alphagov.github.io/tech-docs-gem/create_project/preview/#preview-your-documentation).


## Linting

You should run the linters before pushing any changes to GitHub. To check both Ruby and JavaScript, as CI does:

```shell
bundle exec rake lint
```

This reports problems without changing any files.

| Task | What it does |
|---|---|
| `bundle exec rake lint:ruby` | Check Ruby with RuboCop |
| `bundle exec rake lint:npm` | Check JavaScript with Standard |
| `bundle exec rake lint:ruby:autofix` | Fix the Ruby problems that RuboCop can correct |
| `bundle exec rake lint:npm:autofix` | Fix the JavaScript problems that Standard can correct |

The autofix tasks change your files, so review the changes before committing them. See the [Rakefile](./Rakefile) for more detail.

### Ruby tests

You can run the Ruby test suite with the following command:

```shell
bundle exec rake spec
```

To test a specific file, use Rake's `SPEC` variable and set it to your filepath or directory.  For example `bundle exec rake spec SPEC=spec/govuk_tech_docs/meta_tags_spec.rb`

### JavaScript tests

The JavaScript tests use the [Jasmine test framework][jas].

You can run these tests on their own and see the results in your browser.

1. Run `bundle exec rake jasmine:server`.
2. Go to `http://localhost:8888` in your browser.

To run the JavaScript tests and see the results in your terminal, run:

```
bundle exec rake jasmine:ci
```

## Issue with FFI on OSX Mojave

Users on OSX Mojave (10.14) may get this error when running `bundle exec middleman serve` on apps that use this gem.

There are 3 possible ways to solve this. From best to worst, you can:

* upgrade to macOS 10.15 (Catalina) or higher
* tell rubygems not to use the system ffi by running `gem install ffi -- --disable-system-libffi` in the command line
when the error shows
* pin the ffi version back to 1.12.2 by editing the Gemfile of your app

## Releasing new versions

To release a new version, create a new pull request (PR) that updates [version.rb](lib/govuk_tech_docs/version.rb)
and [CHANGELOG.md](CHANGELOG.md).

Do not include other changes in your pull request, as this makes it easier to find out what was released when. See an
example of a [PR for releasing a new version](https://github.com/alphagov/tech-docs-gem/pull/15).

Travis will automatically release a [new version to Rubygems.org](https://rubygems.org/gems/govuk_tech_docs).

## Licence

Unless stated otherwise, the codebase is released under [the MIT License][mit]. This covers both the codebase and any
sample code in the documentation.

The documentation is [© Crown copyright][copyright] and available under the terms of the [Open Government 3.0][ogl]
licence.

[mit]: LICENCE

[copyright]: http://www.nationalarchives.gov.uk/information-management/re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/

[ogl]: http://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/

[tdt-docs]: https://alphagov.github.io/tech-docs-gem/

[tdt-template]: https://github.com/alphagov/tech-docs-template

[mmt]: https://middlemanapp.com/advanced/project_templates/

[jas]: https://jasmine.github.io/
