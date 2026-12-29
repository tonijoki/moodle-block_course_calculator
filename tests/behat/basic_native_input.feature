@block @block_course_calculator @javascript
Feature: Basic calculator operations use the current visible operand
  In order to trust sequential calculations after editing a number
  As a learner
  I need the calculator to use the operand I can see

  Background:
    Given I log in as "admin"
    And I am on site homepage
    And I turn editing mode on
    And I add the "Course Calculator" block
    And I set the focus on the ".block_course_calculator [data-region='display']" "css_element"

  Scenario: Native text supplies the operand for a pending operation
    When I enter "1+" using the Course Calculator keyboard
    And I replace the Course Calculator display with "8" using native text input
    And I press the enter key
    Then the Course Calculator display should be "9"
    And the Course Calculator operation should be "1+8 ="

  Scenario: Repeated Equals replays an operation until its result is edited
    When I enter "2+3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "5"
    When I press the enter key
    Then the Course Calculator display should be "8"
    When I replace the Course Calculator display with "7" using native text input
    And I press the enter key
    Then the Course Calculator display should be "7"
    And I should see "2" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"

  Scenario: Pasting an expression shows an error and preserves the pending operation
    When I enter "1+" using the Course Calculator keyboard
    And I paste "1/0" at the cursor in the Course Calculator block
    Then the Course Calculator display should be "1/0"
    And the Course Calculator input should be marked invalid with an error message
    And I should see "Invalid number." in the "Course Calculator" "block"
    When I press the enter key
    Then "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I replace the Course Calculator display with "8" using native text input
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "9"

  Scenario: Native correction clears a division error and keeps the pending operation
    When I enter "1/0" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    When I replace the Course Calculator display with "2" using native text input
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "0.5"

  Scenario: Cut, Undo and Redo synchronize with a pending operation
    When I enter "1+82" using the Course Calculator keyboard
    And I press the shift left key
    And I press the ctrl x key
    Then the Course Calculator display should be "8"
    When I press the ctrl z key
    Then the Course Calculator display should be "82"
    When I press the ctrl y key
    Then the Course Calculator display should be "8"
    When I press the enter key
    Then the Course Calculator display should be "9"

  Scenario: Clearing a completed result with Cut leaves an empty draft
    When I enter "2+3" using the Course Calculator keyboard
    And I press the enter key
    And I press the ctrl a key
    And I press the ctrl x key
    And I press the enter key
    Then the Course Calculator display should be ""
    And the Course Calculator input should be marked invalid with an error message
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"

  Scenario: Memory add and percentage use values set without an input event
    When I enter "200+15" using the Course Calculator keyboard
    And the Course Calculator display value changes to "10" without an input event
    And I press "%" in the Course Calculator block
    Then the Course Calculator display should be "20"
    When the Course Calculator display value changes to "7" without an input event
    And I press the following buttons in the Course Calculator block:
      | M+ | C | MR |
    Then the Course Calculator display should be "7"

  Scenario: A recalled value supplies the operand for a pending operation
    When I press the following buttons in the Course Calculator block:
      | 8 | M+ | C | 1 | + | MR | = |
    Then the Course Calculator display should be "9"
    And the Course Calculator operation should be "1+8 ="

  Scenario: Clear entry uses the displayed zero while retaining a pending operation
    When I press the following buttons in the Course Calculator block:
      | 1 | 2 | + | 3 | CE |
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be "12+"
    When I press "=" in the Course Calculator block
    Then the Course Calculator display should be "12"
    And the Course Calculator operation should be "12+0 ="
    When I press the following buttons in the Course Calculator block:
      | CE | = |
    Then the Course Calculator display should be "0"

  @basic_sign_entry
  Scenario Outline: Basic sign starts the pending right operand with the mouse
    When I press the following buttons in the Course Calculator block:
      | 3 | <operator> |
    And I click on ".block_course_calculator button[data-action='sign']" "css_element"
    Then the Course Calculator display should be "-"
    And the Course Calculator operation should be "3<operator>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I press the following buttons in the Course Calculator block:
      | 2 | = |
    Then the Course Calculator display should be "<result>"
    And the Course Calculator operation should be "3<operator>-2 ="
    And the Course Calculator polite status should be "Result: <result>"

    Examples:
      | operator | result |
      | *        | -6     |
      | /        | -1.5   |
      | +        | 1      |
      | -        | 5      |

  @basic_sign_entry
  Scenario: Basic sign toggles before and after the right operand is entered
    When I enter "3*" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator button[data-action='sign']" "css_element"
    And I press the enter key
    Then the Course Calculator display should be "-"
    And the focused element is ".block_course_calculator button[data-action='sign']" "css_element"
    When I press the space key
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be "3*"
    And the focused element is ".block_course_calculator button[data-action='sign']" "css_element"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I press the 2 key
    Then the Course Calculator display should be "2"
    When I click on ".block_course_calculator button[data-action='sign']" "css_element"
    Then the Course Calculator display should be "-2"
    When I enter "+4" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "-2"
    And the Course Calculator operation should be "-6+4 ="

  @basic_sign_entry
  Scenario: Basic sign can start a negative fraction after Clear
    When I press "C" in the Course Calculator block
    And I click on ".block_course_calculator button[data-action='sign']" "css_element"
    Then the Course Calculator display should be "-"
    When I enter ".5" using the Course Calculator keyboard
    Then the Course Calculator display should be "-0.5"
    When I enter "*4" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "-2"

  @basic_sign_entry
  Scenario: Basic sign preserves a completed result's precision when starting a right operand
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "0.3333333333"
    When I press "*" in the Course Calculator block
    And I click on ".block_course_calculator button[data-action='sign']" "css_element"
    Then the Course Calculator display should be "-"
    And the Course Calculator operation should be "0.3333333333*"
    When I enter "30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "-10 000 000 000"
    And the Course Calculator copy data should be "-10000000000"

  @basic_sign_entry
  Scenario: Basic Clear Entry and Memory Recall recover an unfinished negative right operand
    When I press the following buttons in the Course Calculator block:
      | 4 | M+ | C | 3 | / |
    And I click on ".block_course_calculator button[data-action='sign']" "css_element"
    And I press "=" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Invalid number." in the "Course Calculator" "block"
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be "3/"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I click on ".block_course_calculator button[data-action='sign']" "css_element"
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "4"
    When I click on ".block_course_calculator button[data-action='sign']" "css_element"
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "-0.75"
    When I press the following buttons in the Course Calculator block:
      | C | MR |
    Then the Course Calculator display should be "4"

  @basic_sign_entry
  Scenario: Basic sign starts a Finnish comma decimal with an exponent
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on site homepage
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "3+" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator button[data-action='sign']" "css_element"
    And I press the space key
    Then the Course Calculator display should be "-"
    And the focused element is ".block_course_calculator button[data-action='sign']" "css_element"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "2,5e-2" using the Course Calculator keyboard
    Then the Course Calculator display should be "-2.5E-2"
    When I press the enter key
    Then the Course Calculator display should be "2.975"
    And the Course Calculator polite status should be "Tulos: 2.975"

  Scenario: An IME candidate key delivered after compositionend keeps the committed operand
    When I enter "1+" using the Course Calculator keyboard
    And I simulate committing "8" with the late IME key "Enter" in the Course Calculator block
    Then the Course Calculator display should be "8"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the enter key
    Then the Course Calculator display should be "9"

  Scenario Outline: Managed digit entry replaces a whole or partial selection
    When I type "123"
    And I press the home key
    And I press the <selection> key
    And I press the 9 key
    Then the Course Calculator display should be "<result>"

    Examples:
      | selection   | result |
      | ctrl a      | 9      |
      | shift right | 923    |

  Scenario: Inserting and deleting at the caret preserves the other digits
    When I type "123"
    And I press the left key
    And I press the backspace key
    Then the Course Calculator display should be "13"
    When I press the 9 key
    Then the Course Calculator display should be "193"
    When I press the shift right key
    And I press the backspace key
    Then the Course Calculator display should be "19"

  Scenario: Basic keyboard Delete removes the next digit or the selected digits
    When I enter "123" using the Course Calculator keyboard
    And I press the home key
    And I press the right key
    And I press the delete key
    Then the Course Calculator display should be "13"
    When I press the 9 key
    Then the Course Calculator display should be "193"
    When I press the shift right key
    And I press the delete key
    Then the Course Calculator display should be "19"

  Scenario: Basic keyboard Delete skips visual grouping and keeps the digit boundary
    When I enter "12345" using the Course Calculator keyboard
    And I press the home key
    And I press the right key
    And I press the right key
    And I press the delete key
    Then the Course Calculator display should be "1 245"
    When I press the 9 key
    Then the Course Calculator display should be "12 945"
    And the Course Calculator copy data should be "12945"

  Scenario: Basic keyboard Delete leaves the pending operation when deleting the entire entry
    When I enter "12+34" using the Course Calculator keyboard
    And I press the ctrl a key
    And I press the delete key
    Then the Course Calculator display should be ""
    And the Course Calculator operation should be "12+"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I enter "7" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "19"

  Scenario: Basic keyboard Delete at the end preserves the error until the entry is edited
    When I enter "8/0" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    When I press the delete key
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be "8/"
    And I should see "Division by zero is not allowed. Use a nonzero divisor." in the "Course Calculator" "block"
    When I press the ctrl a key
    And I press the delete key
    Then the Course Calculator display should be ""
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I enter "2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "4"

  Scenario: Basic keyboard Delete at the end preserves completed-result precision
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press the delete key
    Then the Course Calculator display should be "0.3333333333"
    When I enter "*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic keyboard Delete preserves the caret in a Finnish decimal
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on site homepage
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "12,34" using the Course Calculator keyboard
    And I press the home key
    And I press the right key
    And I press the delete key
    Then the Course Calculator display should be "1.34"
    When I enter "9+1" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "20.34"
    And the Course Calculator polite status should be "Tulos: 20.34"

  Scenario: Group formatting does not shift a selected digit range
    When I type "12345"
    Then the Course Calculator display should be "12 345"
    When I press the left key
    And I press the left key
    And I press the shift left key
    And I press the shift left key
    And I press the shift left key
    And I press the 9 key
    Then the Course Calculator display should be "1 945"

  Scenario: Basic Copy preserves a partial visible selection and ungroups the whole value
    When I type "12345"
    Then the Course Calculator copy data should be "12345"
    When I press the ctrl a key
    Then the Course Calculator copy data should be "12345"
    When I press the home key
    And I press the right key
    And I press the shift right key
    And I press the shift right key
    And I press the shift right key
    Then the Course Calculator copy data should be "2 3"

  Scenario: Paste inserts into a selection or starts a fresh operand as appropriate
    When I type "123"
    And I press the home key
    And I press the right key
    And I press the shift right key
    And I paste "9" at the cursor in the Course Calculator block
    Then the Course Calculator display should be "193"
    When I enter "+" using the Course Calculator keyboard
    And I paste "8" at the cursor in the Course Calculator block
    Then the Course Calculator display should be "8"
    When I press the enter key
    Then the Course Calculator display should be "201"

  Scenario: A deliberate edit of a completed result ends repeat Equals
    When I enter "12+3" using the Course Calculator keyboard
    And I press the enter key
    And I press the home key
    And I press the shift right key
    And I press the 2 key
    Then the Course Calculator display should be "25"
    When I press the enter key
    Then the Course Calculator display should be "25"

  Scenario: Equals starts a fresh entry even when the result matches the previous operand
    When I enter "1*123" using the Course Calculator keyboard
    And I press the left key
    And I press the enter key
    Then the Course Calculator display should be "123"
    When I press the 7 key
    Then the Course Calculator display should be "7"

  Scenario: Basic mode edits a sign and a decimal or exponent within an operand
    When I enter "1e-7" using the Course Calculator keyboard
    Then the Course Calculator display should be "1E-7"
    When I press the left key
    And I press the shift left key
    And I enter "+" using the Course Calculator keyboard
    Then the Course Calculator display should be "1E+7"
    When I press the left key
    And I enter "-" using the Course Calculator keyboard
    Then the Course Calculator display should be "1E-7"
    When I press the escape key
    And I type "15"
    And I press the left key
    And I type ","
    Then the Course Calculator display should be "1.5"

  Scenario: Percentage keeps the expected operand and final result
    When I enter "200+10%" using the Course Calculator keyboard
    Then the Course Calculator display should be "20"
    When I press the enter key
    Then the Course Calculator display should be "220"

  Scenario: Basic continuation keeps the precision of a third
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I enter "*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic uninterrupted calculation keeps the precision of a third
    When I enter "1/3*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  @memoryshortcuts
  Scenario: Basic memory shortcuts preserve zero, negative decimals and the display focus
    When I enter "8sc4r" using the Course Calculator keyboard
    Then the Course Calculator display should be "8"
    And the Course Calculator polite status should be "Memory recalled."
    When I enter "C0SC5R" using the Course Calculator keyboard
    Then the Course Calculator display should be "0"
    When I enter "C2-3,5" using the Course Calculator keyboard
    And I press the enter key
    And I press the shift s key
    Then the Course Calculator display should be "-1.5"
    And the Course Calculator operation should be "2-3.5 ="
    When I press the escape key
    And I press the shift r key
    Then the Course Calculator display should be "-1.5"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"

  @memoryshortcuts
  Scenario: Basic C cancels the pending operation and repeated Equals like the clear button
    When I enter "6+4c3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "3"
    And the Course Calculator operation should be ""
    When I enter "+5" using the Course Calculator keyboard
    And I press the enter key
    And I press the shift c key
    And I press the enter key
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be ""
    And the Course Calculator history should contain "= 8"

  @memoryshortcuts
  Scenario: Basic MS keeps the exact result for further calculations
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press "MS" in the Course Calculator block
    And I enter "cr*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  @memoryshortcuts
  Scenario: An invalid Basic memory store leaves the previous value available
    When I enter "7s" using the Course Calculator keyboard
    And I type "1.2.3" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator display should be "1.2.3"
    When I press the r key
    Then the Course Calculator display should be "7"
    And the "aria-invalid" attribute of ".block_course_calculator input" "css_element" should contain "false"

  @memoryshortcuts
  Scenario: Modified and composing keys remain available and held shortcuts do not repeat
    When I enter "7sc4" using the Course Calculator keyboard
    Then the Course Calculator should only consume unmodified shortcut keys outside composition
    And the Course Calculator display should be "4"
    When I press the r key
    Then the Course Calculator display should be "7"

  Scenario: Basic memory arithmetic and recall keep a completed result's precision
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "0.3333333333"
    And the Course Calculator copy data should be "0.3333333333"
    When I press the following buttons in the Course Calculator block:
      | M+ | M+ | M- | C | MR |
    Then the Course Calculator display should be "0.3333333333"
    When I enter "*30000000000" using the Course Calculator keyboard
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic repeated Equals uses the unrounded previous result
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press the enter key
    Then the Course Calculator display should be "0.1111111111"
    When I enter "*81000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "9000000000"

  Scenario: Basic editing and restoring a rounded result makes the visible number authoritative
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press the backspace key
    Then the Course Calculator display should be "0.333333333"
    When I press the 3 key
    Then the Course Calculator display should be "0.3333333333"
    When I enter "*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "9999999999"

  Scenario: Basic native replacement of a rounded result discards its saved precision
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I replace the Course Calculator display with "0.3333333333" using native text input
    And I enter "*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "9999999999"

  Scenario: Basic new entry and resets discard saved precision
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I enter "2*3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "6"
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press the following buttons in the Course Calculator block:
      | CE | + | 2 | = |
    Then the Course Calculator display should be "2"
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press the following buttons in the Course Calculator block:
      | C | + | 2 | = |
    Then the Course Calculator display should be "2"

  Scenario: Basic sign and square operations keep precision
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I click on ".block_course_calculator button[data-action='sign']" "css_element"
    Then the Course Calculator display should be "-0.3333333333"
    When I enter "*30000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "-10000000000"
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I click on ".block_course_calculator button[data-action='unary'][data-value='square']" "css_element"
    Then the Course Calculator display should be "0.1111111111"
    When I enter "*90000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic percentage retains the exact scaled operand
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I enter "+100%" using the Course Calculator keyboard
    Then the Course Calculator display should be "0.3333333333"
    When I press the enter key
    And I enter "*15000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic overflow leaves the exact pending operand available for correction
    When I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I enter "*1e309" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Result is too large." in the "Course Calculator" "block"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I replace the Course Calculator display with "3e10" using native text input
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  Scenario: Basic continuation keeps a subnormal result
    When I enter "1e-323/2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "5E-324"
    When I enter "/5e-324" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "1"
