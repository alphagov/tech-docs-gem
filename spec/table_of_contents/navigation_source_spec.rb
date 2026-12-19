require "spec_helper"

describe GovukTechDocs::TableOfContents::NavigationSource do
  subject(:source) { described_class.new }

  it "keeps one navigation for the whole of a build, through garbage collection" do
    app = double("app", build?: true)
    first = source.navigation_for(app).object_id
    GC.start

    expect(source.navigation_for(app).object_id).to eq(first)
  end

  it "gives each build its own" do
    expect(source.navigation_for(double(build?: true))).to_not be(source.navigation_for(double(build?: true)))
  end

  it "gives a new one each time when serving" do
    app = double("app", build?: false)

    expect(source.navigation_for(app)).to_not be(source.navigation_for(app))
  end

  it "gives a new one each time when there is no app" do
    expect(source.navigation_for(nil)).to_not be(source.navigation_for(nil))
  end
end
