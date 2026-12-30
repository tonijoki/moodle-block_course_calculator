@block @block_course_calculator @javascript
Feature: Scientific Clear Entry clears the complete numeric entry
  In order to correct the last operand in a calculation
  As a learner
  I need Clear Entry to remove all digits and any exponent belonging to that operand

  Background:
    Given the following "courses" exist:
      | fullname          | shortname |
      | Calculator course | CALC101   |
    And the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 0             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    And I am on the "Calculator course" course page logged in as admin
    And I set the focus on the ".block_course_calculator [data-region='display']" "css_element"

  Scenario Outline: Clear Entry removes the numeric token and leaves the existing arithmetic prefix
    When I type "<expression>" in the Course Calculator block
    And I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "<cleared>"
    And the Course Calculator copy data should be "<cleared>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the <digit> key
    And I press the enter key
    Then the Course Calculator display should be "<result>"

    Examples:
      | expression          | cleared    | digit | result |
      | 1E-7                | 0          | 7     | 7      |
      | 1E+7                | 0          | 7     | 7      |
      | 1E7                 | 0          | 7     | 7      |
      | 1e-7                | 0          | 7     | 7      |
      | -1E-7               | -          | 7     | -7     |
      | -10                 | -          | 7     | -7     |
      | 200+10              | 200+       | 2     | 202    |
      | 200+0.0000001       | 200+       | 2     | 202    |
      | 200+1E-7            | 200+       | 2     | 202    |
      | 200+1E1             | 200+       | 2     | 202    |
      | 200-1E+1            | 200-       | 2     | 198    |
      | 200*1E1             | 200*       | 2     | 400    |
      | 200/1e7             | 200/       | 2     | 100    |
      | 200+-2.5E-3         | 200+-      | 2     | 198    |
      | 200+1 234,56E-7     | 200+       | 2     | 202    |
      | (2+(3*4))^1E-7      | (2+(3*4))^ | 2     | 196    |
      | 2*(3+1E-7)         | 0          | 7     | 7      |
      | e                  | 0          | 7     | 7      |
      | e*1E-7             | e*         | 2     | 5.4365636569 |

  Scenario Outline: Clear Entry keeps a reliable unfinished function or grouping prefix
    When I type "<expression>" in the Course Calculator block
    And I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "<cleared>"
    And the Course Calculator copy data should be "<cleared>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I enter "<replacement>" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "<result>"

    Examples:
      | expression    | cleared | replacement | result |
      | sin(45        | sin(    | 30)         | 0.5    |
      | 2+sin(45      | 2+sin(  | 30)         | 2.5    |
      | pow(2;3       | pow(2;  | 4)          | 16     |
      | 2*(45         | 2*(     | 3)          | 6      |
      | sin(1E-7      | sin(    | 30)         | 0.5    |
      | pow(2;1E+     | pow(2;  | 3)          | 8      |

  Scenario Outline: Clear Entry resets an unfinished draft with no reliable operand boundary
    When I type "<expression>" in the Course Calculator block
    And I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "0"

    Examples:
      | expression |
      | 2(45       |
      | pow(;3     |
      | sin(1E--7  |

  Scenario: Clear Entry preserves the diagnostic when a function has no entry to remove
    When I type "sin(" in the Course Calculator block
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "sin("
    And the Course Calculator input should be marked invalid with an error message
    When I enter "30)" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "0.5"

  Scenario: Clear Entry preserves an unfinished function with a Finnish decimal argument
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "2+sqrt(4,5" using the Course Calculator keyboard
    And I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "2+sqrt("
    When I enter "2,25)" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "3.5"
    And the Course Calculator polite status should be "Tulos: 3.5"

  Scenario Outline: Clear Entry recovers from errors without treating the draft as a calculation
    When the Course Calculator display value changes to "<expression>" without an input event
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "<cleared>"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"

    Examples:
      | expression     | cleared        |
      | 1E             | 0              |
      | 1E+            | 0              |
      | 1E-            | 0              |
      | 200+1E-        | 200+           |
      | 1+1 23E-7      | 1+             |
      | 1 23+1E-7      | 1 23+          |
      | 200+1E--7      | 0              |
      | 200+1.E--7     | 0              |
      | 1/0E-7         | 1/             |
      | 2*(3+1E-7      | 2*(3+          |
      |                | 0              |

  Scenario: Clear Entry keeps an error when there is no entry to remove
    When I type "200+" in the Course Calculator block
    And I press the enter key
    Then the Course Calculator input should be marked invalid with an error message
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "200+"
    And the Course Calculator input should be marked invalid with an error message
    When I press the 2 key
    Then the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the enter key
    Then the Course Calculator display should be "202"

  Scenario: Clear Entry recovers from an exponent error in Finnish
    Given the Finnish language pack is available locally
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I type "2,5+1E-" in the Course Calculator block
    And I press the enter key
    Then I should see "Täydennä eksponentti numerolla" in the ".block_course_calculator" "css_element"
    And the Course Calculator input should be marked invalid with an error message
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "2.5+"
    And the "aria-invalid" attribute of ".block_course_calculator [data-region='display']" "css_element" should contain "false"
    When I press the 2 key
    And I press the enter key
    Then the Course Calculator display should be "4.5"

  Scenario Outline: Clear Entry resets completed exponent results and preserves history and memory
    When I type "3" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I type "1E-7" in the Course Calculator block
    And I press the enter key
    Then the Course Calculator display should be "1E-7"
    When I set the focus on the ".block_course_calculator button[data-action='clear-entry']" "css_element"
    And I press the <key> key
    Then the Course Calculator display should be "0"
    And the focused element is ".block_course_calculator button[data-action='clear-entry']" "css_element"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "3"

    Examples:
      | key   |
      | enter |
      | space |

  Scenario: Clear Entry removes a recalled exponent operand after an interior operator edit
    When I type "2E-7" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I replace the Course Calculator display with "12+" using native text input
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "12+2E-7"
    When I press the home key
    And I press the right key
    And I press "*" in the Course Calculator block
    Then the Course Calculator display should be "1*2+2E-7"
    When I press "CE" in the Course Calculator block
    Then the Course Calculator display should be "1*2+"
    And the Course Calculator copy data should be "1*2+"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press the 3 key
    And I press the enter key
    Then the Course Calculator display should be "5"
    And the Course Calculator history should contain "1*2+3"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
    When I press "C" in the Course Calculator block
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "2E-7"

  Scenario: Clear Entry uses a native draft and affects only its own calculator instance
    Given the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 1             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    And I reload the page
    When I replace the Course Calculator display with "200+1E-" using native text input
    And I press the 7 key
    And I press "CE" in the Course Calculator block
    Then the Course Calculator displays should be in order:
      | 200+ |
      | 0    |
    When I click on ".block_course_calculator ~ .block_course_calculator button[data-value='4']" "css_element"
    Then the Course Calculator displays should be in order:
      | 200+ |
      | 4    |

  @func09
  Scenario Outline: Scientific Memory Recall starts a new expression after Clear, Clear Entry or Equals
    When I type "<stored>" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I type "<draft>" in the Course Calculator block
    And I press "<button>" in the Course Calculator block
    Then the Course Calculator display should be "<before>"
    When I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "<stored>"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I enter "+1" using the Course Calculator keyboard
    Then the Course Calculator display should be "<stored>+1"

    Examples:
      | stored | draft | button | before |
      | 12     | 6     | C      | 0      |
      | -2.5   | 8     | CE     | 0      |
      | 2E-7   | 6*7   | =      | 42     |

  @func09
  Scenario: Scientific Memory Recall distinguishes an explicit zero from an empty native draft
    When I type "7" in the Course Calculator block
    And I press "M+" in the Course Calculator block
    And I press "C" in the Course Calculator block
    And I press the 0 key
    And I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "07"
    When I press the ctrl a key
    And I press the ctrl x key
    Then the Course Calculator display should be ""
    When I press "MR" in the Course Calculator block
    Then the Course Calculator display should be "7"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"

  @func09 @scientificmemory
  Scenario: Scientific Memory Recall on a fresh calculator uses only its own memory
    Given the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 1             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    And I reload the page
    When I set the focus on the ".block_course_calculator ~ .block_course_calculator button[data-action='memory-recall']" "css_element"
    And I press the space key
    Then the Course Calculator displays should be in order:
      | 0 |
      | 0 |
    And the focused element is ".block_course_calculator ~ .block_course_calculator button[data-action='memory-recall']" "css_element"
    When I type "1.25" in the Course Calculator block
    And I press "MS" in the Course Calculator block
    And I press "C" in the Course Calculator block
    And I click on ".block_course_calculator ~ .block_course_calculator button[data-action='memory-recall']" "css_element"
    Then the Course Calculator displays should be in order:
      | 0 |
      | 0 |
    When I press "MR" in the Course Calculator block
    Then the Course Calculator displays should be in order:
      | 1.25 |
      | 0    |
    When I press "C" in the Course Calculator block
    And I set the focus on the ".block_course_calculator ~ .block_course_calculator input" "css_element"
    And I enter "4" using the Course Calculator keyboard
    And I click on ".block_course_calculator ~ .block_course_calculator button[data-action='memory-store']" "css_element"
    And I press the escape key
    And I click on ".block_course_calculator ~ .block_course_calculator button[data-action='memory-recall']" "css_element"
    And I press "MR" in the Course Calculator block
    Then the Course Calculator displays should be in order:
      | 1.25 |
      | 4    |
