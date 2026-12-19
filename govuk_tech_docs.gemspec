lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)

require "govuk_tech_docs/version"

Gem::Specification.new do |spec|
  spec.name          = "govuk_tech_docs"
  spec.version       = GovukTechDocs::VERSION
  spec.authors       = ["Government Digital Service"]
  spec.email         = ["govuk-dev@digital.cabinet-office.gov.uk"]

  spec.summary = "Gem to distribute the GOV.UK Tech Docs Template"
  spec.description = <<~DESCRIPTION.strip
    Gem to distribute the GOV.UK Tech Docs Template.
    See https://github.com/alphagov/tech-docs-gem for the project.
  DESCRIPTION

  spec.homepage = "https://github.com/alphagov/tech-docs-gem"
  spec.license  = "MIT"

  files_in_git = `git ls-files -z`
                   .split("\x0")
                   .reject do |file|
    file.match?(%r{\A(?:test|spec|features|\.github|documentation)/})
  end

  # The released gem includes the npm packages it needs at runtime. They are not
  # installed here, because a gemspec is evaluated far more often than the gem is
  # built: `rake build` installs them first.
  npm_files = Dir.glob("node_modules/**/*", File::FNM_DOTMATCH)
                 .select { |path| File.file?(path) || File.symlink?(path) }

  spec.files = (files_in_git + npm_files).uniq.sort

  spec.bindir = "exe"
  spec.executables = spec.files
                         .grep(%r{\Aexe/})
                         .map { |file| File.basename(file) }

  spec.require_paths = %w[lib]

  spec.required_ruby_version = ">= 3.3.0"

  spec.add_dependency "autoprefixer-rails"
  spec.add_dependency "chronic"
  spec.add_dependency "concurrent-ruby"

  # TODO: remove once tilt declares this itself.
  spec.add_dependency "csv"

  # middleman-core 4.6.3 depends on haml >= 4.0.5 and < 7.
  spec.add_dependency "haml", ">= 6", "< 8"

  spec.add_dependency "middleman"
  spec.add_dependency "middleman-autoprefixer"
  spec.add_dependency "middleman-compass"
  spec.add_dependency "middleman-livereload"
  spec.add_dependency "middleman-search-gds"

  # middleman-sprockets is very old and out of date.
  # Version 4.1.0 contains a breaking change.
  spec.add_dependency "middleman-sprockets", "4.0.0"

  spec.add_dependency "middleman-syntax"

  # TODO: remove once Active Support declares this itself.
  spec.add_dependency "mutex_m"

  spec.add_dependency "nokogiri"
  spec.add_dependency "openapi3_parser"
  spec.add_dependency "redcarpet"
  spec.add_dependency "sassc-embedded"
  spec.add_dependency "terser", "~> 1.2.3"

  spec.add_development_dependency "benchmark"
  spec.add_development_dependency "byebug"
  spec.add_development_dependency "capybara"
  spec.add_development_dependency "ostruct"
  spec.add_development_dependency "rake"
  spec.add_development_dependency "rspec"
  spec.add_development_dependency "rubocop-govuk"
end