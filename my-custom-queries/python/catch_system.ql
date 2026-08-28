/**
 * @id py/catch-system
 * @name Detect os.system calls
 * @description Identifies calls to os.system and similar functions that enable command injection.
 * @kind problem
 * @problem.severity error
 * @precision medium
 * @tags security
 *       external/cwe/cwe-078
 */

import python
import CustomUtilities

from Call c
where isDangerousFunctionCall(c)
select c, "This calls os.system, which is vulnerable to command injection."
