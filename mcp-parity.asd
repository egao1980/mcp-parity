(defsystem "mcp-parity"
  :version "0.1.5"
  :description "Interop canary: mcp-protocol vs FastMCP 3 / official Node MCP SDK"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "mcp-protocol" "0.2.0")
               "mcp-backend-stdio"
               (:version "mcp-backend-streamable-http" "0.2.0")
               "rpc-protocol"
               "rpc-protocol-json"
               "rpc-backend-inprocess"
               (:version "process-protocol" "0.16.0")
               "process-backend-uiop"
               "http-protocol"
               "http-backend-dexador"
               "http-server-protocol"
               "http-server-backend-hunchentoot"
               "uiop"
               (:version "parity-harness" "0.1.0")
               "rove")
  :properties (:cl-repo (:ci (:with ("dissect"))))
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "catalog")
               (:file "peers")
               (:file "harness")
               (:file "http")
               (:file "report"))
  :in-order-to ((test-op (test-op "mcp-parity/tests"))))

(defsystem "mcp-parity/tests"
  :depends-on ("mcp-parity" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "lisp-client")
               (:file "foreign-client"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "mcp-parity tests failed"))))
