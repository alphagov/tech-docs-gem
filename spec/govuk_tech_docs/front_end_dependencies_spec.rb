require "tmpdir"

RSpec.describe GovukTechDocs::FrontEndDependencies do
  around do |example|
    Dir.mktmpdir do |root|
      @root = root
      example.run
    end
  end

  def install(files)
    files.each do |file|
      FileUtils.mkdir_p(File.dirname(File.join(@root, file)))
      FileUtils.touch(File.join(@root, file))
    end
  end

  it "passes when every required file is there" do
    install(described_class::REQUIRED_FILES)

    expect { described_class.check!(@root) }.not_to raise_error
  end

  it "names the missing files and the command that installs them" do
    install(described_class::REQUIRED_FILES.drop(1))

    expect { described_class.check!(@root) }.to raise_error(described_class::MissingError) { |error|
      expect(error.message).to include(described_class::REQUIRED_FILES.first)
      expect(error.message).to include(%(cd "#{@root}" && npm ci --omit=dev))
    }
  end
end
