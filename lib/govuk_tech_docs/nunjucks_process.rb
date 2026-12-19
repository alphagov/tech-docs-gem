require "json"

module GovukTechDocs
  # A long-running Node process that renders Nunjucks templates.
  #
  # One is shared by everything in a Ruby process, and lasts as long as that
  # process does. It is never shut down explicitly: Node exits when its input
  # closes, which happens when the Ruby process exits. Waiting for it from a
  # finalizer can hang the build, see
  # https://github.com/alphagov/tech-docs-gem/issues/621
  class NunjucksProcess
    Error = Class.new(StandardError)

    # Reads one JSON request per line, and writes one JSON response per line.
    # Lines are split on "\n" only: Node's readline also splits on U+2028 and
    # U+2029, which can appear unescaped inside JSON strings.
    SCRIPT = <<~JS.freeze
      let nunjucks, loadError;
      try {
        nunjucks = require("nunjucks");
      } catch (error) {
        loadError = error;
      }

      function respond(request) {
        try {
          if (loadError) throw loadError;
          const { template, data, searchPaths } = JSON.parse(request);
          const env = nunjucks.configure(searchPaths, { autoescape: true });
          return { html: env.renderString(template, data) };
        } catch (error) {
          return { error: String(error && error.message || error) };
        }
      }

      let buffer = "";
      process.stdin.setEncoding("utf8");
      process.stdin.on("data", (chunk) => {
        buffer += chunk;
        let end;
        while ((end = buffer.indexOf("\\n")) !== -1) {
          process.stdout.write(JSON.stringify(respond(buffer.slice(0, end))) + "\\n");
          buffer = buffer.slice(end + 1);
        }
      });
    JS

    @instances = {}
    @instances_lock = Mutex.new

    # The shared instance for this Ruby process. Instances are kept by process
    # ID because a forked process inherits its parent's pipes, and must not use
    # them.
    def self.for(root)
      @instances_lock.synchronize do
        @instances[[Process.pid, root]] ||= new(root)
      end
    end

    # root is the directory whose node_modules contains nunjucks.
    def initialize(root)
      @root = root
      @lock = Mutex.new
    end

    def pid
      @io&.pid
    end

    def render(template, data, search_paths)
      request = JSON.dump({ template: template, data: data, searchPaths: search_paths })
      response = JSON.parse(exchange(request))
      raise Error, response["error"] if response.key?("error")

      response["html"]
    end

  private

    def exchange(request)
      @lock.synchronize do
        completed = false
        begin
          @io ||= IO.popen(["node", "-e", SCRIPT], "r+:UTF-8", chdir: @root)
          @io.write(request, "\n")
          @io.flush
          response = @io.gets
          raise Error, "The Node process rendering Nunjucks templates exited unexpectedly" unless response

          completed = true
          response
        rescue Errno::EPIPE, IOError => e
          raise Error, "Lost contact with the Node process rendering Nunjucks templates: #{e.message}"
        ensure
          # After a failure or an interrupt, a later request could read this
          # one's response, so start again with a new process.
          discard unless completed
        end
      end
    end

    def discard
      return unless @io

      io = @io
      @io = nil
      begin
        Process.kill(:KILL, io.pid)
      rescue Errno::ESRCH
        # already exited
      end
      io.close
    end
  end
end
