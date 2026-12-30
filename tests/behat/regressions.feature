@block @block_course_calculator @javascript
Feature: Calculator results remain usable at numeric boundaries
  In order to rely on calculations while studying
  As a learner
  I need to edit grouped numbers and reuse small and large results accurately

  Background:
    Given I log in as "admin"
    And I am on site homepage
    And I turn editing mode on
    And I add the "Course Calculator" block

  Scenario: Scientific mode can delete a digit at the end of a grouped number
    Given the Course Calculator block mode is "scientific"
    When I type "1234" in the Course Calculator block
    And I press the end key
    And I press the backspace key
    Then the Course Calculator display should be "123"

  Scenario: Scientific mode paste replaces the initial zero
    Given the Course Calculator block mode is "scientific"
    When I paste "-2^2" at the cursor in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "-4"

  Scenario: Scientific mode has a power button
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 2 | ^ | 3 | = |
    Then the Course Calculator display should be "8"

  Scenario: Scientific results are announced to assistive technology
    Given the Course Calculator block mode is "scientific"
    When I type "2+2" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "4"
    And the Course Calculator should announce "Result: 4"
    And the Course Calculator input should have an accessible name and error description

  Scenario: Calculation errors are programmatically identified
    Given the Course Calculator block mode is "scientific"
    When I type "1/0" in the Course Calculator block
    And I press "=" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator input should have an accessible name and error description

  Scenario Outline: Scientific mode explains how to complete an exponent
    Given the Course Calculator block mode is "scientific"
    When I type "<expression>" in the Course Calculator block
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Complete the exponent with a digit (for example, 1E-7)." in the "Course Calculator" "block"
    When I type "1E-7" in the Course Calculator block
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should not see "Complete the exponent with a digit" in the "Course Calculator" "block"
    When I press the enter key
    Then the Course Calculator display should be "1E-7"

    Examples:
      | expression |
      | 0E         |
      | 1E         |
      | 1E+        |
      | 1E-        |
      | (1E-)      |
      | 1e+        |

  Scenario Outline: Scientific mode distinguishes valid exponents from Euler's constant
    Given the Course Calculator block mode is "scientific"
    When I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "<result>"

    Examples:
      | expression | result       |
      | 1E-7       | 1E-7         |
      | 1e-7       | 1E-7         |
      | 1E+7       | 10 000 000   |
      | e          | 2.7182818285 |
      | e+1        | 3.7182818285 |

  Scenario Outline: Scientific mode suggests corrections only for identifiable errors
    Given the Course Calculator block mode is "scientific"
    When I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "<message>" in the "Course Calculator" "block"

    Examples:
      | expression | message                                                              |
      | 2*(3+1     | Add the missing closing parenthesis.                                 |
      | 2+3)       | Remove the extra closing parenthesis or add its opening parenthesis. |
      | 1/(2-2)    | Division by zero is not allowed. Use a nonzero divisor.              |
      | 2+         | Invalid expression.                                                  |

  Scenario: Basic mode explains how to recover from division by zero
    When I press the following buttons in the Course Calculator block:
      | 1 | / | 0 | = |
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Division by zero is not allowed. Use a nonzero divisor." in the "Course Calculator" "block"
    When I press the following buttons in the Course Calculator block:
      | 2 | = |
    Then the Course Calculator display should be "0.5"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"

  Scenario Outline: Shared calculator buttons include their visible abbreviations in their names
    Given the Course Calculator block mode is "<mode>"
    Then "DEL, Delete previous character" "button" should exist in the "Course Calculator" "block"
    And "CE, Clear current entry" "button" should exist in the "Course Calculator" "block"
    And "C, Clear calculation" "button" should exist in the "Course Calculator" "block"
    And "MC, Clear memory" "button" should exist in the "Course Calculator" "block"
    And "MR, Recall memory" "button" should exist in the "Course Calculator" "block"
    And "M+, Add to memory" "button" should exist in the "Course Calculator" "block"
    And "M-, Subtract from memory" "button" should exist in the "Course Calculator" "block"
    And "MS, Store in memory" "button" should exist in the "Course Calculator" "block"
    And "sqrt, Square root" "button" should exist in the "Course Calculator" "block"

    Examples:
      | mode       |
      | basic      |
      | scientific |

  Scenario: Scientific buttons expose their command names and distinguish the two e keys
    Given the Course Calculator block mode is "scientific"
    Then "DEG, Degrees" "button" should exist in the "Course Calculator" "block"
    And "RAD, Radians" "button" should exist in the "Course Calculator" "block"
    And "sin, Sine" "button" should exist in the "Course Calculator" "block"
    And "cos, Cosine" "button" should exist in the "Course Calculator" "block"
    And "tan, Tangent" "button" should exist in the "Course Calculator" "block"
    And "asin, Inverse sine" "button" should exist in the "Course Calculator" "block"
    And "acos, Inverse cosine" "button" should exist in the "Course Calculator" "block"
    And "atan, Inverse tangent" "button" should exist in the "Course Calculator" "block"
    And "ln, Natural logarithm" "button" should exist in the "Course Calculator" "block"
    And "log, Common logarithm" "button" should exist in the "Course Calculator" "block"
    And "exp, Exponential function" "button" should exist in the "Course Calculator" "block"
    And "abs, Absolute value" "button" should exist in the "Course Calculator" "block"
    And "pow, Power function" "button" should exist in the "Course Calculator" "block"
    And the "aria-label" attribute of ".block_course_calculator button[data-value='e']" "css_element" should contain "Euler's number"
    And the "aria-label" attribute of ".block_course_calculator button[data-value='E']" "css_element" should contain "E, power of ten"

  Scenario: The scientific percentage button keeps its error until the expression is corrected
    Given the Course Calculator block mode is "scientific"
    When I type "1/0+10" in the Course Calculator block
    And I press "%" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Division by zero is not allowed." in the "Course Calculator" "block"
    When I type "10+20" in the Course Calculator block
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should not see "Division by zero is not allowed." in the "Course Calculator" "block"
    When I press the following buttons in the Course Calculator block:
      | % | = |
    Then the Course Calculator display should be "12"

  Scenario: The scientific percentage key keeps its error until the expression is corrected
    Given the Course Calculator block mode is "scientific"
    When I type "(1/0)" in the Course Calculator block
    And I press the % key
    Then the Course Calculator input should be marked invalid with an error message
    And I should see "Division by zero is not allowed." in the "Course Calculator" "block"
    When I type "25" in the Course Calculator block
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should not see "Division by zero is not allowed." in the "Course Calculator" "block"
    When I press the % key
    Then the Course Calculator display should be "0.25"

  @a11y09
  Scenario: Calculator text has sufficient contrast in the active Moodle theme
    Given the Course Calculator block mode is "scientific"
    When I type "2+2" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator history should contain "2+2"
    When I type "1/0" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator text contrast should meet WCAG AA
    And the Course Calculator control contrast should meet WCAG AA

  @a11y09
  Scenario: Basic calculator controls have contrasting boundaries and keyboard focus
    Given the Course Calculator block mode is "basic"
    When I press the following buttons in the Course Calculator block:
      | 1 | 2 | + | 3 |
    Then the Course Calculator operation should be "12+"
    And the Course Calculator text contrast should meet WCAG AA
    And the Course Calculator control contrast should meet WCAG AA
    When I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='history-clear']" "css_element"
    And the Course Calculator keyboard focus contrast should meet WCAG AA
    When I press the shift tab key
    Then the focused element is ".block_course_calculator [data-region='display']" "css_element"
    And the Course Calculator keyboard focus contrast should meet WCAG AA

  @a11y09
  Scenario: Scientific calculator contrast survives Bootstrap dark colors
    Given the Course Calculator block mode is "scientific"
    When I use the "dark" calculator contrast fixture
    Then the Course Calculator text contrast should meet WCAG AA
    And the Course Calculator control contrast should meet WCAG AA
    When I hover ".block_course_calculator button[data-action='evaluate']" "css_element"
    Then the Course Calculator Equals hover contrast should meet WCAG AA
    When I set the focus on the ".block_course_calculator button[data-value='.']" "css_element"
    And I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    And the Course Calculator keyboard focus contrast should meet WCAG AA
    When I click on ".block_course_calculator button[data-action='angle-mode'][data-value='RAD']" "css_element"
    Then the Course Calculator selected angle modes should be in order:
      | RAD |
    And the Course Calculator text contrast should meet WCAG AA
    And the Course Calculator control contrast should meet WCAG AA

  @a11y09
  Scenario: Calculator fallback surfaces retain readable text in a dark color scheme
    Given the Course Calculator block mode is "scientific"
    When I use the "dark fallback" calculator contrast fixture
    Then the Course Calculator text contrast should meet WCAG AA
    And the Course Calculator control contrast should meet WCAG AA

  Scenario: Scientific mode preserves small nonzero results
    Given the Course Calculator block mode is "scientific"
    When I type "1/100000000000" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "1E-11"

  Scenario: Scientific mode can reuse a result with a negative exponent
    Given the Course Calculator block mode is "scientific"
    When I type "1/10000000000" in the Course Calculator block
    And I press "=" in the Course Calculator block
    And I press "*" in the Course Calculator block
    And I type "10000000000"
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "1"

  Scenario: Scientific mode can reuse a result with a positive exponent
    Given the Course Calculator block mode is "scientific"
    When I type "pow(10;21)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    And I press "/" in the Course Calculator block
    And I type "100000000000000000000"
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "10"

  Scenario Outline: Scientific mode applies powers before unary minus
    Given the Course Calculator block mode is "scientific"
    When I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "<result>"

    Examples:
      | expression | result |
      | -2^2       | -4     |
      | (-2)^2     | 4      |
      | 2^-2       | 0.25   |
      | 2^3^2      | 512    |

  Scenario: Basic mode preserves small nonzero results
    When I type "1" in the Course Calculator block
    And I press "/" in the Course Calculator block
    And I type "100000000000" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "1E-11"

  Scenario Outline: Scientific mode accepts negative operands from the keyboard
    Given the Course Calculator block mode is "scientific"
    When I type "0" in the Course Calculator block
    And I enter "<expression>" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "<result>"

    Examples:
      | expression | result |
      | 2*-3       | -6     |
      | 2--3       | 5      |
      | 2^-2       | 0.25   |
      | -2^2       | -4     |

  Scenario: Scientific mode accepts the equals key
    Given the Course Calculator block mode is "scientific"
    When I type "2+2" in the Course Calculator block
    And I press the = key
    Then the Course Calculator display should be "4"

  Scenario: Basic mode accepts a pasted exponent without changing its value
    When I type "1e-10" in the Course Calculator block
    And I press "*" in the Course Calculator block
    And I type "10000000000" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "1"

  Scenario: Basic mode reports numeric overflow
    When I type "1e200" in the Course Calculator block
    And I click on "Square" "button" in the "Course Calculator" "block"
    Then I should see "Result is too large." in the "Course Calculator" "block"

  Scenario Outline: Calculator memory rejects an overflowing sum
    Given the Course Calculator block mode is "<mode>"
    When I type "1e308" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    Then I should see "Result is too large." in the "Course Calculator" "block"

    Examples:
      | mode       |
      | basic      |
      | scientific |

  Scenario Outline: Successful scientific memory arithmetic clears its previous overflow error
    Given the Course Calculator block mode is "scientific"
    When I type "<operand>" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    Then I should see "Result is too large." in the "Course Calculator" "block"
    And the Course Calculator input should be marked invalid with an error message
    When I press the home key
    And I press the backspace key
    Then the Course Calculator input should be marked invalid with an error message
    When I press "M-" in the Course Calculator block
    Then the Course Calculator display should be "<operand>"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should not see "Result is too large." in the "Course Calculator" "block"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I press "C" in the Course Calculator block
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "0"

    Examples:
      | operand |
      | 1E308   |
      | -1E308  |

  Scenario: Replacing an exponent sign with the same sign preserves a memory error until recovery
    Given the Course Calculator block mode is "scientific"
    When I type "1E+308" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    Then I should see "Result is too large." in the "Course Calculator" "block"
    And the Course Calculator input should be marked invalid with an error message
    When I press the home key
    And I press the right key
    And I press the right key
    And I press the shift right key
    And I press "+" in the Course Calculator block
    Then the Course Calculator display should be "1E+308"
    And the Course Calculator input should be marked invalid with an error message
    When I press "M-" in the Course Calculator block
    Then the Course Calculator display should be "1E+308"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And I should not see "Result is too large." in the "Course Calculator" "block"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press "C" in the Course Calculator block
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "0"

  Scenario: Successful scientific memory arithmetic preserves an unrelated percentage error
    Given the Course Calculator block mode is "scientific"
    When I type "1E308/1" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    Then I should see "Result is too large." in the "Course Calculator" "block"
    When I press the % key
    Then the Course Calculator input should be marked invalid with an error message
    When I press "M-" in the Course Calculator block
    Then the Course Calculator display should be "1E308/1"
    And I should see "Result is too large." in the "Course Calculator" "block"
    And the Course Calculator input should be marked invalid with an error message
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"

  Scenario Outline: Scientific mode reports undefined tangent values
    Given the Course Calculator block mode is "scientific"
    When I press "<angle_mode>" in the Course Calculator block
    And I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then I should see "Value is outside the valid function range." in the "Course Calculator" "block"

    Examples:
      | angle_mode | expression |
      | DEG        | tan(90)    |
      | DEG        | tan(270)   |
      | RAD        | tan(pi/2)  |

  Scenario Outline: Scientific mode keeps defined tangent values available
    Given the Course Calculator block mode is "scientific"
    When I press "<angle_mode>" in the Course Calculator block
    And I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be approximately "1"

    Examples:
      | angle_mode | expression |
      | DEG        | tan(45)    |
      | RAD        | tan(pi/4)  |
