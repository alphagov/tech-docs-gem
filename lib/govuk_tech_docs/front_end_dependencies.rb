module GovukTechDocs
  # The files from npm packages that the gem cannot work without.
  #
  # The released gem includes them. A checkout of this repository, including one
  # used through `git:` or `path:` in a Gemfile, needs `npm ci` to be run.
  #
  # This has no dependencies, so that the Rakefile can use it.
  module FrontEndDependencies
    class MissingError < StandardError; end

    ROOT = File.expand_path("../..", __dir__)

    REQUIRED_FILES = %w[
      node_modules/govuk-frontend/package.json
      node_modules/govuk-frontend/dist/govuk/_base.scss
      node_modules/govuk-frontend/dist/govuk/components/button/macro.njk
      node_modules/nunjucks/package.json
    ].freeze

    def self.check!(root = ROOT)
      missing = REQUIRED_FILES.reject { |file| File.file?(File.join(root, file)) }
      return if missing.empty?

      raise MissingError, <<~MESSAGE
        govuk_tech_docs is missing files that npm installs:
        #{missing.map { |file| "  #{file}" }.join("\n")}

        To install them, run:
          cd "#{root}" && npm ci --omit=dev
      MESSAGE
    end
  end
end
