require "capybara/rspec"
require "uri"

# The multipage sidebar lists the headings of every page. Several pages can
# share heading text ("Overview", "Examples"), so ids have to be made unique on
# each page without the sidebar being given different ids from the pages it
# links to.
RSpec.describe "Sidebar links to headings on other pages" do
  before { rebuild_site! }

  it "only links to heading ids that exist on the page they point at" do
    broken = sidebar_heading_links.reject { |link| link[:exists] }

    expect(broken).to be_empty, <<~MESSAGE
      Sidebar links point at headings that do not exist on the target page:
      #{broken.map { |link| "  #{link[:target]}##{link[:fragment]} (in the sidebar of #{link[:source]})" }.uniq.first(10).join("\n")}
    MESSAGE
  end

  it "checks pages that share heading text, so the check is not vacuous" do
    links = sidebar_heading_links
    duplicate_pages = %w[a b c].map { |letter| "duplicate-headings-#{letter}.html" }

    duplicate_pages.each do |target|
      # each page really has these ids of its own...
      expect(heading_ids(target)).to include("overview", "examples")
      # ...and other pages' sidebars link to headings on it
      expect(links.count { |link| link[:target] == target }).to be_positive
    end
  end

  def sidebar_heading_links
    html_files.flat_map do |file|
      source = relative_path(file)

      sidebar_of(file).all("a[href*='#']", visible: :all).filter_map do |anchor|
        target_url = URI.join("http://site.test/#{source}", anchor[:href])
        next if target_url.fragment.to_s.empty?

        target = target_url.path.delete_prefix("/")
        target += "index.html" if target.empty? || target.end_with?("/")
        next if target == source # a link within the page's own content

        { source:, target:, fragment: target_url.fragment, exists: heading_ids(target).include?(target_url.fragment) }
      end
    end
  end

  def build_dir
    File.expand_path("spec/test-site/build")
  end

  def html_files
    Dir.glob(File.join(build_dir, "**", "*.html")).sort
  end

  def relative_path(file)
    file.delete_prefix("#{build_dir}/")
  end

  def sidebar_of(file)
    Capybara.string(File.read(file)).find("#toc", visible: :all)
  rescue Capybara::ElementNotFound
    Capybara.string("")
  end

  def heading_ids(relative_file)
    @heading_ids ||= {}
    @heading_ids[relative_file] ||= begin
      path = File.join(build_dir, relative_file)
      page = Capybara.string(File.read(path))
      page.all("main h1[id], main h2[id], main h3[id], main h4[id], main h5[id], main h6[id]", visible: :all).map { |heading| heading[:id] }
    end
  end
end
