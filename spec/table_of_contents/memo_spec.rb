require "spec_helper"

describe GovukTechDocs::TableOfContents::Memo do
  subject(:memo) { described_class.new }

  it "computes a value once for each key" do
    computed = []
    values = %w[a b a].map { |key| memo.fetch(key) { computed.push(key) && key.upcase } }

    expect(values).to eq(%w[A B A])
    expect(computed).to eq(%w[a b])
  end

  it "remembers that there is no value" do
    memo.fetch("a") { nil } # rubocop:disable Style/RedundantFetchBlock -- not Hash#fetch

    expect(memo.fetch("a") { "computed again" }).to be_nil
  end

  it "does not remember a failure" do
    expect { memo.fetch("a") { raise "boom" } }.to raise_error("boom")
    expect(memo.fetch("a") { "value" }).to eq("value")
  end
end
