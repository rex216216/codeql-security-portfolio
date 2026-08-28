/**
 * Custom utilities for Python CodeQL queries
 */

import python
import semmle.python.dataflow.new.DataFlow

/**
 * Checks if a function call is to os.system or similar dangerous functions
 */
predicate isDangerousFunctionCall(Call c) {
  exists(Attribute attr |
    c.getFunc() = attr and
    attr.getObject().(Name).getId() = "os" and
    attr.getName() in ["system", "popen", "execl", "execv", "spawn"]
  )
}

/**
 * Checks if a call is to a dangerous command execution function
 */
predicate isCommandInjectionSink(DataFlow::Node sink) {
  exists(Call c, Attribute attr |
    c = sink.asExpr() and
    c.getFunc() = attr and
    attr.getObject().(Name).getId() in ["os", "subprocess"] and
    attr.getName() in ["system", "popen", "call", "run", "Popen", "check_call", "check_output"]
  )
}

/**
 * Checks if a data flow node originates from a call to built-in input()
 */
predicate isUserInputSource(DataFlow::Node source) {
  exists(Call call |
    call.getFunc().(Name).getId() = "input" and
    source.asExpr() = call
  )
}
