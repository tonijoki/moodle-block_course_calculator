@block @block_course_calculator @javascript
Feature: Scientific functions start at the expected operand
  In order to enter functions without rewriting an expression
  As a learner
  I need typed functions and unary controls to use the intended operand

  Background:
    Given the following "courses" exist:
      | fullname          | shortname |
      | Calculator course | CALC101   |
    And the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 0             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    And I am on the "Calculator course" course page logged in as admin
    And I set the focus on the ".block_course_calculator [data-region='display']" "css_element"

  Scenario Outline: Typed functions start from Clear and replace a completed result
    When I press "C" in the Course Calculator block
    And I enter "<function>" using the Course Calculator keyboard
    Then the Course Calculator display should be "<function>"
    When I press the enter key
    Then the Course Calculator display should be "<result>"
    When I enter "9" using the Course Calculator keyboard
    And I press the enter key
    And I enter "<function>" using the Course Calculator keyboard
    Then the Course Calculator display should be "<function>"
    When I press the enter key
    Then the Course Calculator display should be "<result>"
    And the Course Calculator operation should be "<function> ="

    Examples:
      | function   | result |
      | cos(0)     | 1      |
      | sqrt(81)   | 9      |
      | sin(30)    | 0.5    |
      | exp(0)     | 1      |
      | pow(2;3)   | 8      |

  Scenario: Typing a function at an interior caret preserves the digits to its right
    When I enter "81" using the Course Calculator keyboard
    And I press the enter key
    And I press the home key
    And I enter "sqrt(" using the Course Calculator keyboard
    Then the Course Calculator display should be "sqrt(81"
    When I press the end key
    And I enter ")" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "9"

  Scenario: Typing over part of a result preserves the unselected digits
    When I enter "129" using the Course Calculator keyboard
    And I press the enter key
    And I press the home key
    And I press the shift right key
    And I enter "abs(-1)*" using the Course Calculator keyboard
    Then the Course Calculator display should be "abs(-1)*29"
    When I press the enter key
    Then the Course Calculator display should be "29"

  Scenario: Typed constants can start a calculation and the exponent key still extends a number
    When I enter "pi" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "3.1415926536"
    When I enter "e" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "2.7182818285"
    When I enter "2" using the Course Calculator keyboard
    And I press the enter key
    And I enter "E3" using the Course Calculator keyboard
    Then the Course Calculator display should be "2E3"
    When I press the enter key
    Then the Course Calculator display should be "2000"
    When I enter "2e-3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "0.002"

  Scenario Outline: Unary controls fill the missing operand while preserving precedence
    When I enter "<prefix>" using the Course Calculator keyboard
    And I click on ".block_course_calculator button[data-action='unary'][data-value='<control>']" "css_element"
    Then the Course Calculator display should be "<placeholder>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I enter "<operand>" using the Course Calculator keyboard
    Then the Course Calculator display should be "<expression>"
    When I press the enter key
    Then the Course Calculator display should be "<result>"
    And the Course Calculator operation should be "<expression> ="

    Examples:
      | prefix | control    | placeholder  | operand | expression    | result      |
      | 2+     | sqrt       | 2+sqrt(0)    | 81      | 2+sqrt(81)    | 11          |
      | 2+     | square     | 2+((0)^2)    | 3       | 2+((3)^2)     | 11          |
      | 2+     | reciprocal | 2+(1/(0))    | 4       | 2+(1/(4))     | 2.25        |
      | 2/     | reciprocal | 2/(1/(0))    | 4       | 2/(1/(4))     | 8           |
      | 2^     | square     | 2^((0)^2)    | 3       | 2^((3)^2)     | 512         |
      | 1234+  | sqrt       | 1234+sqrt(0) | 81      | 1234+sqrt(81) | 1243        |
      | 2^-    | square     | 2^-((0)^2)   | 3       | 2^-((3)^2)    | 0.001953125 |
      | 2E-3+  | square     | 2E-3+((0)^2) | 3       | 2E-3+((3)^2)  | 9.002       |

  Scenario: A unary control can fill a function argument inside open parentheses
    When I enter "pow(2;" using the Course Calculator keyboard
    And I click on ".block_course_calculator button[data-action='unary'][data-value='sqrt']" "css_element"
    Then the Course Calculator display should be "pow(2;sqrt(0)"
    When I enter "9" using the Course Calculator keyboard
    And I press the end key
    And I enter ")" using the Course Calculator keyboard
    Then the Course Calculator display should be "pow(2;sqrt(9))"
    When I press the enter key
    Then the Course Calculator display should be "8"

  Scenario: A unary control wraps a complete literal with a signed exponent
    When I enter "1.5E-1" using the Course Calculator keyboard
    And I click on ".block_course_calculator button[data-action='unary'][data-value='square']" "css_element"
    Then the Course Calculator display should be "(1.5E-1)^2"
    When I press the enter key
    Then the Course Calculator display should be "0.0225"

  Scenario Outline: A unary control leaves an unfinished exponent editable
    When I enter "<literal>" using the Course Calculator keyboard
    And I click on ".block_course_calculator button[data-action='unary'][data-value='<control>']" "css_element"
    Then the Course Calculator display should be "<literal>"
    And I should see "Complete the exponent with a digit (for example, 1E-7)." in the "Course Calculator" "block"
    And the Course Calculator input should be marked invalid with an error message
    When I enter "2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "<result>"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"

    Examples:
      | literal | control    | result |
      | 2E-     | sqrt       | 0.02   |
      | 2E+     | reciprocal | 200    |
      | 2E      | square     | 200    |

  Scenario Outline: Unary controls wrap malformed operands so they can be corrected
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "<language>"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I replace the Course Calculator display with "<operand>" using native text input
    And I click on ".block_course_calculator button[data-action='unary'][data-value='<control>']" "css_element"
    Then the Course Calculator display should be "<wrapped>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "<wrapped>"
    And the Course Calculator input should be marked invalid with an error message
    And I should see "<error>" in the ".block_course_calculator" "css_element"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the delete key
    Then the Course Calculator display should be "<wrapped>"
    And the Course Calculator input should be marked invalid with an error message
    When I replace the Course Calculator display with "<corrected>" using native text input
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "<result>"

    Examples:
      | language | control    | operand | wrapped   | error                | corrected | result       |
      | en       | sqrt       | 8 1     | sqrt(8 1) | Invalid number.      | sqrt(81)  | 9            |
      | en       | square     | 1 2     | (1 2)^2   | Invalid number.      | (12)^2    | 144          |
      | en       | reciprocal | 1 2     | 1/(1 2)   | Invalid number.      | 1/(12)    | 0.0833333333 |
      | en       | square     | 1@2     | (1@2)^2   | Invalid expression.  | (12)^2    | 144          |
      | fi       | sqrt       | 8 1     | sqrt(8 1) | Virheellinen luku.   | sqrt(81)  | 9            |
      | fi       | square     | 1 2     | (1 2)^2   | Virheellinen luku.   | (12)^2    | 144          |
      | fi       | reciprocal | 0 ,25   | 1/(0 ,25) | Virheellinen luku.   | 1/(0,25)  | 4            |

  Scenario Outline: Unary controls reject a whitespace-only operand
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "<language>"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I replace the Course Calculator display with "   " using native text input
    And I press the following buttons in the Course Calculator block:
      | sqrt | square | reciprocal |
    Then the Course Calculator copy data should be ""
    And the Course Calculator input should be marked invalid with an error message
    And I should see "<error>" in the ".block_course_calculator" "css_element"

    Examples:
      | language | error                       |
      | en       | Invalid expression.         |
      | fi       | Virheellinen laskutoimitus. |

  Scenario: Finnish typed functions and keyboard unary placement accept decimal commas
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "sqrt(2,25)" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "1.5"
    When I enter "2/" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator button[data-action='unary'][data-value='reciprocal']" "css_element"
    And I press the space key
    Then the Course Calculator display should be "2/(1/(0))"
    And the focused element is ".block_course_calculator button[data-action='unary'][data-value='reciprocal']" "css_element"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "4,5" using the Course Calculator keyboard
    Then the Course Calculator display should be "2/(1/(4.5))"
    When I press the enter key
    Then the Course Calculator display should be "9"
    And the Course Calculator polite status should be "Tulos: 9"
