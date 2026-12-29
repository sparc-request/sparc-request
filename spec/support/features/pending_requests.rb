require 'capybara/rails'

module Features
  # Counts every XHR and fetch a page makes, so wait_for_javascript_to_finish
  # can wait for all of them, not just jQuery.ajax. rails-ujs remote links and
  # forms use plain XHRs, which jQuery.active never sees.
  #
  # The count drops on `loadend`, which fires after a response's handlers have
  # run (including rails-ujs running a .js response). A request those handlers
  # start, such as a bootstrap-table refresh, is counted before the first one
  # is counted as finished.
  class PendingRequestsMiddleware
    SCRIPT = <<~HTML.freeze
      <script>
      (function() {
        if (window.__pendingRequests !== undefined) return;
        window.__pendingRequests = 0;
        function done() { window.__pendingRequests--; }

        var send = XMLHttpRequest.prototype.send;
        XMLHttpRequest.prototype.send = function() {
          window.__pendingRequests++;
          this.addEventListener('loadend', done);
          try {
            return send.apply(this, arguments);
          } catch (e) {
            this.removeEventListener('loadend', done);
            done();
            throw e;
          }
        };

        if (window.fetch) {
          var fetch = window.fetch;
          window.fetch = function() {
            window.__pendingRequests++;
            return fetch.apply(this, arguments).finally(done);
          };
        }
      })();
      </script>
    HTML

    def initialize(app)
      @app = app
    end

    def call(env)
      status, headers, body = @app.call(env)
      return [status, headers, body] unless headers['Content-Type'].to_s.start_with?('text/html')

      html = +''
      body.each { |part| html << part }
      body.close if body.respond_to?(:close)

      # Put it first in <head> so it is in place before any app script runs.
      html = html.sub(/<head(\s[^>]*)?>/i) { |tag| tag + SCRIPT }
      headers['Content-Length'] = html.bytesize.to_s if headers['Content-Length']

      [status, headers, [html]]
    end
  end
end

Capybara.app = Features::PendingRequestsMiddleware.new(Capybara.app)
