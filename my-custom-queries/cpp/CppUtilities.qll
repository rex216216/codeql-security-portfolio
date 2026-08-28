/**
 * Custom utilities for C/C++ CodeQL queries
 */

import cpp

/** Names of unsafe C string copy functions that do not perform bounds checking. */
private string unsafeStringCopyFunction() {
  result = "strcpy" or
  result = "strcat" or
  result = "sprintf" or
  result = "gets"
}

/**
 * Checks if a function call is to an unsafe string copy function such as strcpy
 */
predicate isUnsafeStringCopy(FunctionCall fc) {
  fc.getTarget().getName() = unsafeStringCopyFunction()
}
