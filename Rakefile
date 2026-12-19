require "bundler/gem_tasks"
require "rspec/core/rake_task"
require_relative "lib/govuk_tech_docs/front_end_dependencies"

namespace :npm do
  desc "Install npm packages, including the test and lint tools"
  task :install do
    sh "npm ci --include=dev"
  end

  # Everything in node_modules gets packaged, so leave out the test and lint tools
  desc "Install only the npm packages that go into the built gem"
  task :install_production do
    sh "npm ci --omit=dev"
    GovukTechDocs::FrontEndDependencies.check!(__dir__)
  end
end

Rake::Task[:build].enhance(["npm:install_production"])

RSpec::Core::RakeTask.new(:spec)
Rake::Task[:spec].enhance(["npm:install"])

namespace :jasmine do
  desc "Test JavaScript with headless browser"
  task ci: "npm:install" do
    sh "npm test"
  end
  desc "Test JavaScript in browser"
  task server: "npm:install" do
    sh "npm run test-server"
  end
end

namespace :lint do
  desc "Lint Ruby"
  task :ruby do
    sh "rubocop spec/test-site documentation lib spec Rakefile"
  end

  desc "Lint Ruby with auto-fix"
  task "ruby:autofix" do
    sh "rubocop -a spec/test-site documentation lib spec Rakefile"
  end

  desc "Lint JavaScript"
  task npm: "npm:install" do
    sh "npm run lint --silent"
  end

  desc "Lint JavaScript with auto-fix"
  task "npm:autofix" => "npm:install" do
    sh "npm run lint:fix --silent"
  end
end

desc "Lint Ruby and JavaScript"
task lint: ["lint:ruby", "lint:npm"]

task default: ["lint", "spec", "jasmine:ci"]
