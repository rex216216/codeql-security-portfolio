/**
 * @id cpp/unsafe-strcpy-call
 * @name Find calls to unsafe string copy functions
 * @description Identifies calls to strcpy and similar functions that can cause buffer overflow.
 * @kind problem
 * @problem.severity error
 * @precision medium
 * @tags security
 *       external/cwe/cwe-120
 */

import cpp
import CppUtilities

from FunctionCall fc
where isUnsafeStringCopy(fc)
select fc, "This is a call to " + fc.getTarget().getName() + ", which can cause buffer overflow."
