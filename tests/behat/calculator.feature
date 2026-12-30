@block @block_course_calculator @javascript
Feature: Use the Course Calculator block
  In order to work with calculations in a block region
  As an administrator
  I need the Course Calculator block to support its main user flows

  Background:
    Given I log in as "admin"
    And I am on site homepage
    And I turn editing mode on
    And I add the "Course Calculator" block

  Scenario: Basic mode performs a simple calculation
    Then the Course Calculator mode badge should be "BASIC"
    And the Course Calculator input should have an accessible name and error description
    When I press the following buttons in the Course Calculator block:
      | 2 | + | 2 | = |
    Then the Course Calculator display should be "4"
    And the Course Calculator operation should be "2+2 ="
    And the Course Calculator history should contain "2+2"
    And the Course Calculator history should contain "= 4"

  @a11y04
  Scenario Outline: The Basic display identifies both parts of a pending calculation
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "12<operator>3" using the Course Calculator keyboard
    Then the Course Calculator input should have an accessible name and error description
    And the Course Calculator operation should be "12<operator>"
    And the Course Calculator display should be "3"
    And the Course Calculator pending descriptions should be in order:
      | <description> |
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"

    Examples:
      | operator | description   |
      | +        | 12, Add.      |
      | -        | 12, Subtract. |
      | *        | 12, Multiply. |
      | /        | 12, Divide.   |

  @a11y04
  Scenario: Basic pending context survives memory recall, Clear Entry and percentage
    When I press the following buttons in the Course Calculator block:
      | 5 | M+ | C | 2 | 0 | 0 | + | MR |
    Then the Course Calculator display should be "5"
    And the Course Calculator pending descriptions should be in order:
      | 200, Add. |
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "0"
    And the Course Calculator pending descriptions should be in order:
      | 200, Add. |
    When I press the following buttons in the Course Calculator block:
      | 1 | 0 | % |
    Then the Course Calculator display should be "20"
    And the Course Calculator pending descriptions should be in order:
      | 200, Add. |
    When I press "C" in the Course Calculator block
    Then the Course Calculator operation should be ""
    And the Course Calculator pending descriptions should be in order:
      | |

  @a11y04
  Scenario: Basic pending context remains during errors and clears on successful Equals
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "27/0" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    And the Course Calculator input should have an accessible name and error description
    And the Course Calculator pending descriptions should be in order:
      | 27, Divide. |
    When I press "CE" in the Course Calculator block
    And I press the 3 key
    And I press the enter key
    Then the Course Calculator display should be "9"
    And the Course Calculator operation should be "27/3 ="
    And the Course Calculator pending descriptions should be in order:
      | |
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "3"
    And the Course Calculator operation should be "9/3 ="
    And the Course Calculator pending descriptions should be in order:
      | |

  @a11y04
  Scenario: The Scientific display keeps the whole draft in the labelled input
    Given the Course Calculator block mode is "scientific"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "12+3^2" using the Course Calculator keyboard
    Then the Course Calculator display should be "12+3^2"
    And the Course Calculator operation should be ""
    And the Course Calculator input should have an accessible name and error description
    When I press the enter key
    Then the Course Calculator display should be "21"
    And the Course Calculator operation should be "12+3^2 ="
    And the Course Calculator history should contain "12+3^2"

  Scenario: Calculator initialisation does not move keyboard focus
    Then the Course Calculator input should not be focused

  Scenario Outline: Keyboard keypad activation keeps focus and evaluates once per key press
    Given the Course Calculator block mode is "<mode>"
    When I set the focus on the ".block_course_calculator button[data-value='3']" "css_element"
    And I press the space key
    Then the focused element is ".block_course_calculator button[data-value='3']" "css_element"
    When I press the tab key
    Then the focused element is ".block_course_calculator button[data-value='+']" "css_element"
    When I press the enter key
    Then the focused element is ".block_course_calculator button[data-value='+']" "css_element"
    When I press the shift tab key
    And I press the space key
    Then the focused element is ".block_course_calculator button[data-value='3']" "css_element"
    When I press the tab key
    And I press the tab key
    And I press the tab key
    And I press the tab key
    And I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    When I press the enter key
    Then the Course Calculator display should be "6"
    And the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the space key
    Then the Course Calculator display should be "<repeatresult>"
    And the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    And I should see "2" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the shift tab key
    Then the focused element is ".block_course_calculator button[data-value='.']" "css_element"

    Examples:
      | mode       | repeatresult |
      | basic      | 9            |
      | scientific | 6            |

  Scenario Outline: Pointer keypad input can continue with typing and recover from an error
    Given the Course Calculator block mode is "<mode>"
    When I press "8" in the Course Calculator block
    Then the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I enter "/0" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I press "C" in the Course Calculator block
    And I enter "8/2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "4"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"

    Examples:
      | mode       |
      | basic      |
      | scientific |

  Scenario: Scientific keypad edits preserve the caret for continued typing
    Given the Course Calculator block mode is "scientific"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I type "12"
    And I press the home key
    And I press the right key
    And I press "9" in the Course Calculator block
    Then the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I type "8"
    Then the Course Calculator display should be "1 982"

  @scientificmemory @accessibility
  Scenario: Scientific MS accepts keyboard activation between M minus and the angle controls
    Given the Course Calculator block mode is "scientific"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "sin(30)" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator button[data-action='memory-subtract']" "css_element"
    And I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    And the Course Calculator keyboard focus contrast should meet WCAG AA in scientific mode
    When I press the enter key
    Then the Course Calculator polite status should be "Memory: 0.5"
    And the Course Calculator display should be "sin(30)"
    And the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    When I press the space key
    Then the Course Calculator polite status should be "Memory: 0.5"
    And the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    When I press the tab key
    Then the focused element is ".block_course_calculator button[data-value='DEG']" "css_element"
    And the ".advanced-calculator" "css_element" should meet accessibility standards

  Scenario: Scientific angle, memory and history buttons retain keyboard focus
    Given the Course Calculator block mode is "scientific"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I type "3"
    And I set the focus on the ".block_course_calculator button[data-action='memory-add']" "css_element"
    And I press the space key
    Then the focused element is ".block_course_calculator button[data-action='memory-add']" "css_element"
    When I set the focus on the ".block_course_calculator button[data-value='DEG']" "css_element"
    And I press the tab key
    And I press the enter key
    Then the focused element is ".block_course_calculator button[data-value='RAD']" "css_element"
    And the Course Calculator selected angle modes should be in order:
      | RAD |
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I press the escape key
    And I set the focus on the ".block_course_calculator button[data-action='memory-recall']" "css_element"
    And I press the space key
    Then the focused element is ".block_course_calculator button[data-action='memory-recall']" "css_element"
    And the Course Calculator display should be "3"
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I press the enter key
    And I press the tab key
    And I press the space key
    Then the focused element is ".block_course_calculator button[data-action='history-clear']" "css_element"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the shift tab key
    Then the focused element is ".block_course_calculator [data-region='display']" "css_element"

  Scenario: Switching angle modes moves the checkmark and keeps trigonometric results correct
    Given the Course Calculator block mode is "scientific"
    Then the Course Calculator selected angle modes should be in order:
      | DEG |
    When I type "sin(30)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "0.5"
    When I press "RAD" in the Course Calculator block
    Then the Course Calculator selected angle modes should be in order:
      | RAD |
    When I type "sin(pi/6)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "0.5"
    When I press "DEG" in the Course Calculator block
    Then the Course Calculator selected angle modes should be in order:
      | DEG |
    When I type "sin(30)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "0.5"

  Scenario Outline: History is a named ordered list below the block heading
    Given the Course Calculator block mode is "<mode>"
    Then "h3.card-title" "css_element" should exist in the "Course Calculator" "block"
    And "h4.advanced-calculator__history-title" "css_element" should exist in the "Course Calculator" "block"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the following buttons in the Course Calculator block:
      | 1 | + | 1 | = |
    Then I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the following buttons in the Course Calculator block:
      | 2 | + | 2 | = |
      | 3 | + | 3 | = |
      | 4 | + | 4 | = |
      | 5 | + | 5 | = |
      | 6 | + | 6 | = |
    Then I should see "5" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    And I should see "= 12" in the ".block_course_calculator ol[data-region='history'] > li:first-child" "css_element"
    And I should see "= 4" in the ".block_course_calculator ol[data-region='history'] > li:last-child" "css_element"
    When I click on "Clear history" "button" in the "Course Calculator" "block"
    Then "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"

    Examples:
      | mode       |
      | basic      |
      | scientific |

  Scenario: Basic mode DEL removes the latest digit
    When I press the following buttons in the Course Calculator block:
      | 1 | 2 | 3 | DEL |
    Then the Course Calculator display should be "12"

  Scenario: Basic mode C clears the current calculation
    When I press the following buttons in the Course Calculator block:
      | 9 | + | 1 | C |
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be ""

  Scenario: Basic mode CE clears only the current entry
    When I press the following buttons in the Course Calculator block:
      | 1 | 2 | + | 3 | CE |
    Then the Course Calculator display should be "0"
    And the Course Calculator operation should be "12+"

  Scenario: Basic mode percent works in addition
    When I press the following buttons in the Course Calculator block:
      | 2 | 0 | 0 | + | 1 | 0 | % | = |
    Then the Course Calculator display should be "220"
    And the Course Calculator operation should be "200+20 ="

  @memoryshortcuts
  Scenario: Basic MS replaces memory and keeps the pending operation
    When I press the following buttons in the Course Calculator block:
      | 9 | MS | C | 7 | + | 2 | MS |
    Then the Course Calculator display should be "2"
    And the Course Calculator operation should be "7+"
    And the Course Calculator polite status should be "Memory: 2"
    When I press the following buttons in the Course Calculator block:
      | = | C | MR |
    Then the Course Calculator display should be "2"
    And the Course Calculator history should contain "= 9"
    When I press the following buttons in the Course Calculator block:
      | C | 5 | M+ | C | 3 | M- | C | MR |
    Then the Course Calculator display should be "4"
    When I press the following buttons in the Course Calculator block:
      | MC | MR |
    Then the Course Calculator polite status should be "Memory is empty."

  @memoryshortcuts @accessibility
  Scenario: Basic MS follows M minus in the tab order and supports both activation keys
    Given I set the focus on the ".block_course_calculator button[data-action='memory-subtract']" "css_element"
    When I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    And the Course Calculator keyboard focus contrast should meet WCAG AA
    When I press the enter key
    Then the Course Calculator polite status should be "Memory: 0"
    And the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    When I press the space key
    Then the Course Calculator polite status should be "Memory: 0"
    And the focused element is ".block_course_calculator button[data-action='memory-store']" "css_element"
    When I press the tab key
    Then the focused element is ".block_course_calculator button[data-action='percent']" "css_element"
    And the ".advanced-calculator" "css_element" should meet accessibility standards

  Scenario: Basic mode memory recall returns the stored value
    When I press the following buttons in the Course Calculator block:
      | 5 | M+ | C | MR |
    Then the Course Calculator display should be "5"

  Scenario: Basic mode memory clear removes the stored value
    When I press the following buttons in the Course Calculator block:
      | 5 | M+ | C | MC | MR |
    Then the Course Calculator display should be "0"

  Scenario: Scientific mode groups large numbers in the display
    Given the Course Calculator block mode is "scientific"
    Then the Course Calculator mode badge should be "SCIENTIFIC"
    When I press the following buttons in the Course Calculator block:
      | 1 | 0 | 0 | 0 | 0 | 0 | 0 | + | 1 | = |
    Then the Course Calculator display should be "1 000 001"
    And the Course Calculator operation should be "1 000 000+1 ="

  Scenario: Scientific mode percent works in addition
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 1 | 0 | + | 2 | 0 | % | = |
    Then the Course Calculator display should be "12"
    And the Course Calculator operation should be "10+2 ="

  Scenario: Scientific mode supports square root
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 9 | sqrt | = |
    Then the Course Calculator display should be "3"
    And the Course Calculator operation should be "sqrt(9) ="

  Scenario: Scientific functions can be used with calculator buttons
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | sin | 3 | 0 | ) | = |
    Then the Course Calculator display should be approximately "0.5"

  Scenario: Scientific power function can be used with calculator buttons
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | pow | 2 | ; | 1 | 0 | ) | = |
    Then the Course Calculator display should be approximately "1024"

  Scenario: Scientific constants can start a calculation
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | pi | = |
    Then the Course Calculator display should be approximately "3.1415926536"

  Scenario: Scientific mode CE clears only the current entry
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 1 | 2 | + | 3 | CE |
    Then the Course Calculator display should be "12+"

  Scenario: Scientific mode memory recall returns the stored value
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 8 | M+ | C | MR |
    Then the Course Calculator display should be "8"

  Scenario Outline: Scientific mode matches reference calculations
    Given the Course Calculator block mode is "scientific"
    When I type "<expression>" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be approximately "<result>"

    Examples:
      | expression      | result       |
      | 2+2*3           | 8            |
      | (2+2)*3         | 12           |
      | 10/4            | 2.5          |
      | sqrt(2)         | 1.4142135624 |
      | sin(30)         | 0.5          |
      | cos(60)         | 0.5          |
      | tan(45)         | 1            |
      | asin(0.5)       | 30           |
      | acos(0.5)       | 60           |
      | atan(1)         | 45           |
      | log(100)        | 2            |
      | ln(e)           | 1            |
      | exp(1)          | 2.7182818285 |
      | 2^10            | 1024         |
      | 5!              | 120          |
      | abs(-12.5)      | 12.5         |
      | round(2.6)      | 3            |
      | floor(2.9)      | 2            |
      | ceil(2.1)       | 3            |

  Scenario: Scientific mode supports two argument power function
    Given the Course Calculator block mode is "scientific"
    When I type "pow(2;10)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be approximately "1024"

  Scenario: Scientific mode supports minimum and maximum functions
    Given the Course Calculator block mode is "scientific"
    When I type "min(4;2;8)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be approximately "2"
    When I press "C" in the Course Calculator block
    And I type "max(4;2;8)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be approximately "8"

  Scenario: Basic mode uses dot decimals for Moodle answer compatibility
    Then the Course Calculator mode badge should be "BASIC"
    When I press the following buttons in the Course Calculator block:
      | 1 | . | 2 | + | 2 | . | 3 | = |
    Then the Course Calculator display should be "3.5"
    And the Course Calculator operation should be "1.2+2.3 ="

  Scenario: Basic mode normalises typed comma decimals to dot decimals
    Then the Course Calculator mode badge should be "BASIC"
    When I type "1,2" in the Course Calculator block
    And I press "+" in the Course Calculator block
    And I type "2,3" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "3.5"
    And the Course Calculator operation should be "1.2+2.3 ="

  Scenario: Scientific mode uses dot decimals for Moodle answer compatibility
    Given the Course Calculator block mode is "scientific"
    When I press the following buttons in the Course Calculator block:
      | 6 | . | 0 | - | 0 | . | 1 | = |
    Then the Course Calculator display should be "5.9"
    And the Course Calculator operation should be "6.0-0.1 ="

  Scenario: Scientific mode normalises typed comma decimals to dot decimals
    Given the Course Calculator block mode is "scientific"
    When I type "6,0-0,1" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "5.9"
    And the Course Calculator operation should be "6.0-0.1 ="

  @quiz
  Scenario: Course Calculator block can be shown on a quiz activity page
    Given the following "courses" exist:
      | fullname | shortname | category |
      | Calculator course | CALC101 | 0 |
    And the following "activities" exist:
      | activity | course  | name          | intro      |
      | quiz     | CALC101 | Practice quiz | Quiz intro |
    And I am on the "Calculator course" "course" page
    When I click on "Practice quiz" "link" in the "region-main" "region"
    And I turn editing mode on
    And I add the "Course Calculator" block
    Then the Course Calculator mode badge should be "BASIC"
