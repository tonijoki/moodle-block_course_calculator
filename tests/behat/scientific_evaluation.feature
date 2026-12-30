@block @block_course_calculator @javascript
Feature: Scientific evaluation requires valid expressions and finite literals
  In order to trust the result of a calculation
  As a learner
  I need invalid expressions and overflowing literals to produce a recoverable error

  Background:
    Given the following "courses" exist:
      | fullname          | shortname |
      | Calculator course | CALC101   |
    And the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      |
    And I am on the "Calculator course" course page logged in as admin
    And the Course Calculator block mode is "scientific"

  @scientificmemory
  Scenario: Scientific MS replaces memory with a draft evaluated in the selected angle mode
    When I type "9" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    And I type "cos(0)" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    Then the Course Calculator polite status should be "Memory: 1"
    When I press "RAD" in the Course Calculator block
    And I type "sin(pi/2)" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    Then the Course Calculator display should be "sin(pi/2)"
    And the Course Calculator polite status should be "Memory: 1"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the escape key
    And I enter "sqrt(" using the Course Calculator keyboard
    And I press "MR" in the Course Calculator block
    And I enter ")+2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "3"
    When I press the following buttons in the Course Calculator block:
      | M+ | C | 2 | M- | C | MR |
    Then the Course Calculator display should be "2"
    When I press the following buttons in the Course Calculator block:
      | MC | MR |
    Then the Course Calculator polite status should be "Memory is empty."

  @scientificmemory
  Scenario: Scientific MS preserves the full precision of a completed result
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "1/3" using the Course Calculator keyboard
    And I press the enter key
    And I press "MS" in the Course Calculator block
    Then the Course Calculator display should be "0.3333333333"
    And the Course Calculator operation should be "1/3 ="
    When I press "C" in the Course Calculator block
    And I enter "3*(" using the Course Calculator keyboard
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "3*(0.3333333333333333"
    When I enter ")*10000000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "10000000000"

  @scientificmemory
  Scenario: Scientific MS stores a negative decimal in scientific notation
    When I type "-2,5E-7" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    And I press "C" in the Course Calculator block
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "-2.5E-7"
    When I enter "*10000000" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "-2.5"

  @scientificmemory
  Scenario: Scientific MS rejects edited and incomplete expressions without losing memory
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "8" using the Course Calculator keyboard
    And I press "MS" in the Course Calculator block
    And I enter "+1" using the Course Calculator keyboard
    And I press the enter key
    And I enter "sqrt(" using the Course Calculator keyboard
    And I press "MS" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator display should be "sqrt("
    When I type "1/0" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator display should be "1/0"
    When I press the escape key
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "8"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"

  Scenario Outline: Scientific evaluation rejects misplaced operands and operators
    Given I type "<expression>" in the Course Calculator block
    And I record Course Calculator status messages
    When I press the enter key
    Then I should see "Invalid expression." in the "Course Calculator" "block"
    And the Course Calculator display should be "<expression>"
    And the Course Calculator input should be marked invalid with an error message
    And the Course Calculator input should have an accessible name and error description
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the recorded Course Calculator status messages should be:
      | |
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"

    Examples:
      | expression    |
      | 2(3)+         |
      | !3            |
      | 3()           |
      | 2+            |
      | pow((2;3))    |
      | max(1;(2;3))  |
      | pow(2;)       |
      | pow(;3)       |

  Scenario Outline: Scientific evaluation reports overflow at the literal
    Given I type "<expression>" in the Course Calculator block
    And I record Course Calculator status messages
    When I press "=" in the Course Calculator block
    Then I should see "Result is too large." in the "Course Calculator" "block"
    And the Course Calculator display should be "<expression>"
    And the Course Calculator input should be marked invalid with an error message
    And the Course Calculator input should have an accessible name and error description
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the recorded Course Calculator status messages should be:
      | |

    Examples:
      | expression        |
      | 1E309             |
      | -1E309            |
      | 1/1E309           |
      | 0*1E309           |
      | (1-(2/1E309))     |
      | min(1E309;7)      |
      | atan(-1E+309)     |
      | (1E309)^0         |

  Scenario Outline: Scientific evaluation accepts valid syntax and binary64 boundaries
    When I type "<expression>" in the Course Calculator block
    And I press the enter key
    Then the Course Calculator display should be "<result>"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"

    Examples:
      | expression            | result                  |
      | 3!!                   | 720                     |
      | -3!                   | -6                      |
      | 2^-3^2                | 0.001953125             |
      | pow((2);max(1;3))     | 8                       |
      | 1.7976931348623157E308 | 1.7976931348623157E+308  |
      | 1E-309                | 1E-309                  |
      | 5E-324                | 5E-324                  |
      | 1E-325                | 0                       |
      | 1,5E+2                | 150                     |

  Scenario: Scientific validation leaves an incomplete draft editable
    Given I type "6+7" in the Course Calculator block
    And I press the enter key
    And the Course Calculator polite status should be "Result: 13"
    And I record Course Calculator status messages
    When I type "2(3)+" in the Course Calculator block
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I set the focus on the ".block_course_calculator button[data-action='evaluate']" "css_element"
    And I press the space key
    Then the Course Calculator input should be marked invalid with an error message
    And the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    And the Course Calculator display should be "2(3)+"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the recorded Course Calculator status messages should be:
      | |
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I press the home key
    And I press the right key
    And I enter "*" using the Course Calculator keyboard
    And I press the end key
    And I press the 4 key
    And I press the enter key
    Then the Course Calculator display should be "10"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should see "2" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the recorded Course Calculator status messages should be:
      | Result: 10 |

  Scenario: Finnish Scientific evaluation reports overflow and accepts a corrected comma decimal
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    And I replace the Course Calculator display with "1/1,5E309" using native text input
    And I record Course Calculator status messages
    When I press "=" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Tulos on liian suuri." in the ".block_course_calculator [role='alert']" "css_element"
    And the Course Calculator display should be "1/1,5E309"
    And the Course Calculator input should have an accessible name and error description
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the recorded Course Calculator status messages should be:
      | |
    When I replace the Course Calculator display with "1/1,25E+2" using native text input
    And I press the enter key
    Then the Course Calculator display should be "0.008"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And the Course Calculator polite status should be "Tulos: 0.008"
