(in-package #:mcp-parity)

;;; Peer plumbing lives in parity-harness; this file names mcp's peers.

(defparameter *harness* (ph:make-harness "mcp-parity")
  "MCP_PARITY_* overrides, peers in peers/.")

(defparameter *peer-root* (ph:harness-root *harness*)
  "Directory containing node/ and python/ peer programs.")

(defun peers-enabled-p ()
  (ph:peers-enabled-p *harness*))

(defun node-available-p ()
  (ph:node-available-p *harness* "node/server.mjs" "node/node_modules"))

(defun python-available-p ()
  (ph:python-available-p *harness* "python/server.py"))

(defun peer-available-p (kind)
  (ecase kind
    (:node (node-available-p))
    (:python (python-available-p))
    (:lisp t)))

(defun http-peer-available-p (kind)
  (and (peer-available-p kind)
       (ecase kind
         (:node (ph:peer-files-p *harness* "node/http-server.mjs"))
         (:python (ph:peer-files-p *harness* "python/http_server.py"))
         (:lisp t))))

(defun %free-port ()
  (ph:free-port))

(defun peer-server-command (kind)
  (ecase kind
    (:node (ph:node-command *harness* "server.mjs"))
    (:python (ph:python-command *harness* "server.py"))))

(defun lisp-server-command ()
  (list (or (ph:find-program *harness* "ros") "ros") "-Q"
        "-l" (uiop:native-namestring
              (asdf:system-relative-pathname "mcp-parity" "scripts/lisp-server.lisp"))))

(defun client-command (kind server-cmd)
  (ecase kind
    (:node (apply #'ph:node-command *harness* "client.mjs" server-cmd))
    (:python (append (ph:python-command *harness* "client.py") server-cmd))))

(defun http-server-command (kind port)
  (ecase kind
    (:node (ph:node-command *harness* "http-server.mjs" (princ-to-string port)))
    (:python (ph:python-command *harness* "http_server.py" (princ-to-string port)))))

(defun http-client-command (kind url)
  (ecase kind
    (:node (ph:node-command *harness* "http-client.mjs" url))
    (:python (ph:python-command *harness* "http_client.py" url))))

(defun start-peer-http-server (kind &key (port (%free-port)) (timeout 60))
  "→ (values peer port url)."
  (let ((peer (ph:start-peer (http-server-command kind port)
                             :port port :timeout timeout)))
    (values peer port (format nil "http://127.0.0.1:~a/mcp" port))))

(defun stop-peer-http-server (peer)
  (ph:stop-peer peer))

(defmacro with-peer-http-server ((url-var kind) &body body)
  (let ((peer (gensym "PEER"))
        (port (gensym "PORT")))
    `(if (eq ,kind :lisp)
         (call-with-lisp-http-server (lambda (,url-var) ,@body))
         (multiple-value-bind (,peer ,port ,url-var)
             (start-peer-http-server ,kind)
           (declare (ignore ,port))
           (unwind-protect (progn ,@body)
             (stop-peer-http-server ,peer))))))
