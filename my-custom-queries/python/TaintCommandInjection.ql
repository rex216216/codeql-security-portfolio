/**
 * @id py/taint-command-injection
 * @name Command Injection via input()
 * @kind path-problem
 * @problem.severity error
 */
import python
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking
import semmle.python.ApiGraphs
import semmle.python.Concepts

// Create a taint tracking configuration module using the modern ConfigSig API
module CustomTaintTrackingConfig implements DataFlow::ConfigSig {
  
  // Define the taint source: untrusted user input
  predicate isSource(DataFlow::Node source) {
    // Identify calls to Python's built-in input() function via the API graph
    source = API::builtin("input").getACall()
    or
    // Catch standard calls to the input() function via the control flow graph
    exists(CallNode call |
      call.getFunction().(NameNode).getId() = "input" and
      source.asCfgNode() = call
    )
  }

  // Define the taint sink: the execution point where tainted data becomes dangerous
  predicate isSink(DataFlow::Node sink) {
    exists(SystemCommandExecution sys |
      // Target the specific argument passed into a system command execution (e.g., os.system)
      sink = sys.getCommand()
    )
  }
}

// Instantiate the global taint tracking computation using the configuration
module CustomFlow = TaintTracking::Global<CustomTaintTrackingConfig>;

// Dynamically import the PathGraph to track the exact path from source to sink
import CustomFlow::PathGraph

from CustomFlow::PathNode source, CustomFlow::PathNode sink
where CustomFlow::flowPath(source, sink)
select sink.getNode(), source, sink, "Command injection from user input."
