require "govuk_tech_docs/table_of_contents/navigation"

module GovukTechDocs
  module TableOfContents
    # Decides how long a `Navigation` lasts.
    #
    # The navigation is part of the layout of every page, and filling it means
    # rendering and parsing every other page. Done afresh for each page that is
    # O(pages²): a site of ~700 pages performs ~490,000 page renders. So
    # `middleman build` keeps one for the whole build. Under `middleman server`
    # pages can change between requests, so each call gets a new one.
    class NavigationSource
      def initialize
        # Only the keys are weak. A navigation is referenced by nothing else, so
        # a map with weak values would lose it at the next garbage collection.
        @navigations = ObjectSpace::WeakKeyMap.new
        @mutex = Mutex.new
      end

      def navigation_for(app)
        return Navigation.new unless app.respond_to?(:build?) && app.build?

        @mutex.synchronize { @navigations[app] ||= Navigation.new }
      end

      # Shared by every page of a build
      DEFAULT = new
    end
  end
end
