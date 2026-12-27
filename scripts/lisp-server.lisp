;;;; Minimal stdio MCP server for foreign clients. Load noise on stderr only.
;;;; It loads what CL_SOURCE_REGISTRY names: see LISP-SERVER-ENVIRONMENT.

(let ((*standard-output* *error-output*))
  (require "asdf"))

(setf *debugger-hook*
      (lambda (c h)
        (declare (ignore h))
        (format *error-output* "~&lisp-server: ~A~%" c)
        (uiop:quit 1)))

#+sbcl (sb-ext:disable-debugger)

(defun call-with-ci-muffles (fn)
  #+sbcl
  (handler-bind ((sb-ext:defconstant-uneql #'continue))
    (funcall fn))
  #-sbcl
  (funcall fn))

(let ((*standard-output* *error-output*)
      (*trace-output* *error-output*))
  (call-with-ci-muffles
   (lambda ()
     (dolist (system '("mcp-backend-stdio" "rpc-protocol-json"))
       (asdf:load-system system)))))

(mcp-backend-stdio:use-stdio-mcp-backend)

(defun %elicitation-params ()
  (mcp-protocol:json-object
   "message" "need a value"
   "requestedSchema"
   (mcp-protocol:json-object
    "type" "object"
    "properties" (mcp-protocol:json-object
                  "value" (mcp-protocol:json-object "type" "string"))
    "required" #("value"))))

(defun %need-input-handler (waiting-box args)
  (declare (ignore args))
  (if (car waiting-box)
      (progn
        (setf (car waiting-box) nil)
        (mcp-protocol:request-elicitation (%elicitation-params)))
      (progn
        (setf (car waiting-box) t)
        (mcp-protocol:tool-result
         (list (mcp-protocol:make-text-content "got-input"))))))

(let ((server (make-instance 'mcp-protocol:mcp-server
                             :name "mcp-parity-lisp" :version "0.1.0"
                             :instructions "stdio dual-era parity fixture"))
      (waiting-box (list t)))
  (mcp-protocol:register-tool
   server
   (mcp-protocol:make-mcp-tool
    "echo" :description "echo msg"
    :input-schema (mcp-protocol:json-object
                   "type" "object"
                   "properties" (mcp-protocol:json-object
                                 "msg" (mcp-protocol:json-object "type" "string"))
                   "required" #("msg"))
    :handler (lambda (args)
               (mcp-protocol:tool-result
                (list (mcp-protocol:make-text-content
                       (or (mcp-protocol:param args "msg") "")))))))
  (mcp-protocol:register-tool
   server
   (mcp-protocol:make-mcp-tool
    "need-input" :description "trigger elicitation / input_required"
    :input-schema (mcp-protocol:json-object "type" "object")
    :handler (lambda (args)
               (%need-input-handler waiting-box args))))
  (mcp-protocol:register-resource
   server
   (mcp-protocol:make-mcp-resource
    "memo://hi" :name "hi"
    :handler (lambda (res)
               (declare (ignore res))
               "hello")))
  (mcp-protocol:register-prompt
   server
   (mcp-protocol:make-mcp-prompt
    "greet" :description "say hi"
    :handler (lambda (args)
               (declare (ignore args))
               (mcp-protocol:json-object
                "messages"
                (vector (mcp-protocol:json-object
                         "role" "user"
                         "content" (mcp-protocol:make-text-content "say hi")))))))
  (mcp-protocol:mcp-serve server)
  (uiop:quit 0))
