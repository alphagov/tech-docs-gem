require "tmpdir"

RSpec.describe GovukTechDocs::NunjucksProcess do
  subject(:nunjucks) { described_class.new(gem_root) }

  let(:gem_root) { File.expand_path("../..", __dir__) }

  def render(template, data = {})
    nunjucks.render(template, data, [])
  end

  it "renders a template with its data" do
    expect(render("Hello {{ name }}", { name: "World" })).to eq("Hello World")
  end

  it "escapes the data" do
    expect(render("{{ name }}", { name: "<b>" })).to eq("&lt;b&gt;")
  end

  it "passes through non-ASCII text, including Unicode line separators" do
    text = "£ – é \u2028 \u2029 \n end"

    expect(render("{{ text }}", { text: text })).to eq(text)
    expect(render("next")).to eq("next")
  end

  it "reuses one Node process" do
    render("one")
    first = nunjucks.pid
    render("two")

    expect(nunjucks.pid).to eq(first)
  end

  it "reports template errors, and carries on working" do
    expect { render("{% if %}") }.to raise_error(described_class::Error)
    expect(render("still here")).to eq("still here")
  end

  it "starts a new Node process if the last one died" do
    render("one")
    first = nunjucks.pid
    Process.kill(:KILL, first)

    expect { render("two") }.to raise_error(described_class::Error)
    expect(render("three")).to eq("three")
    expect(nunjucks.pid).not_to eq(first)
  end

  it "reports that nunjucks is missing" do
    Dir.mktmpdir do |empty_root|
      process = described_class.new(empty_root)

      expect { process.render("x", {}, []) }.to raise_error(described_class::Error, /nunjucks/)
    end
  end

  it "does not leave threads or finalizers waiting on the Node process" do
    threads = Thread.list.size
    render("one")

    expect(Thread.list.size).to eq(threads)
  end

  describe ".for" do
    it "shares one instance within a process" do
      expect(described_class.for(gem_root)).to be(described_class.for(gem_root))
    end

    it "gives a forked process its own instance, leaving the parent's working" do
      parent = described_class.for(gem_root)
      parent.render("warm up", {}, [])

      reader, writer = IO.pipe
      child = fork do
        reader.close
        own = described_class.for(gem_root)
        html = own.render("from child", {}, [])
        writer.puts [own.equal?(parent), own.pid == parent.pid, html].join(",")
        writer.close
        exit!(0)
      end
      writer.close

      expect(reader.read.strip).to eq("false,false,from child")
      Process.wait(child)
      expect(parent.render("from parent", {}, [])).to eq("from parent")
    end
  end
end
