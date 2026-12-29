@block @block_course_calculator @javascript
Feature: Course Calculator integrates with Moodle course and quiz pages
  In order to provide a calculator without granting administrator rights
  As a teacher
  I need to configure it on my course and make it available during quiz attempts

  Background:
    Given the following "users" exist:
      | username |
      | teacher1 |
      | student1 |
    And the following "courses" exist:
      | fullname          | shortname |
      | Calculator course | CALC101   |
    And the following "course enrolments" exist:
      | user     | course  | role           |
      | teacher1 | CALC101 | editingteacher |
      | student1 | CALC101 | student        |

  Scenario: A teacher can add a calculator and save scientific mode through the edit form
    Given I am on the "Calculator course" course page logged in as teacher1
    And I turn editing mode on
    When I add the "Course Calculator" block
    And I configure the "Course Calculator" block
    And I set the following fields to these values:
      | Calculator mode | Scientific |
    And I press "Save changes"
    Then the Course Calculator mode badge should be "SCIENTIFIC"
    And the Course Calculator input should have an accessible name and error description
    When I type "sqrt(9)" in the Course Calculator block
    And I press "=" in the Course Calculator block
    Then the Course Calculator display should be "3"

  Scenario: An authenticated learner can add a calculator to the dashboard
    Given I log in as "student1"
    And I follow "Dashboard"
    And I turn editing mode on
    When I add the "Course Calculator" block
    Then the Course Calculator mode badge should be "BASIC"
    When I press the following buttons in the Course Calculator block:
      | 2 | + | 3 | = |
    Then the Course Calculator display should be "5"
    And the focused element is ".block_course_calculator [data-region='display']" "css_element"
    When I enter "4+2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "6"
    When I press the tab key
    And I press the enter key
    Then the focused element is ".block_course_calculator button[data-action='history-clear']" "css_element"
    And "li" "css_element" should not exist in the ".block_course_calculator ol[data-region='history']" "css_element"

  @memoryshortcuts
  Scenario: Existing calculator instances on the same page operate independently
    Given the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 0             |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 1             |
    When I am on the "Calculator course" course page logged in as teacher1
    Then the Course Calculator input should have an accessible name and error description
    And I press the following buttons in the Course Calculator block:
      | 2 | + | 3 | = |
    Then the Course Calculator displays should be in order:
      | 5 |
      | 0 |
    When I click on ".block_course_calculator ~ .block_course_calculator button[data-value='4']" "css_element"
    Then the Course Calculator displays should be in order:
      | 5 |
      | 4 |
    And the focused element is ".block_course_calculator ~ .block_course_calculator [data-region='display']" "css_element"
    When I enter "+2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator displays should be in order:
      | 5 |
      | 6 |
    When I enter "sc" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "scr" using the Course Calculator keyboard
    Then the Course Calculator displays should be in order:
      | 5 |
      | 0 |
    When I set the focus on the ".block_course_calculator ~ .block_course_calculator [data-region='display']" "css_element"
    And I press the r key
    Then the Course Calculator displays should be in order:
      | 5 |
      | 6 |

  Scenario: Two scientific calculators keep independent angle selections and checkmarks
    # The configdata values set calculatormode to scientific on both block instances.
    Given the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 0             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 1             | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    When I am on the "Calculator course" course page logged in as teacher1
    Then the Course Calculator selected angle modes should be in order:
      | DEG |
      | DEG |
    When I click on ".block_course_calculator ~ .block_course_calculator button[data-action='angle-mode'][data-value='RAD']" "css_element"
    Then the Course Calculator selected angle modes should be in order:
      | DEG |
      | RAD |
    When I press "RAD" in the Course Calculator block
    And I click on ".block_course_calculator ~ .block_course_calculator button[data-action='angle-mode'][data-value='DEG']" "css_element"
    Then the Course Calculator selected angle modes should be in order:
      | RAD |
      | DEG |

  @a11y04
  Scenario: Basic pending descriptions are localized and scoped to their own calculators
    Given the Finnish language pack is available locally
    And the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | defaultweight |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 0             |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      | 1             |
    And I am on the "Calculator course" course page logged in as student1
    And I follow "Preferences" in the user menu
    And I follow "Preferred language"
    And I set the field "Preferred language" to "fi"
    And I press "Save changes"
    And I am on "Calculator course" course homepage
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "12,5+3" using the Course Calculator keyboard
    And I set the focus on the ".block_course_calculator ~ .block_course_calculator [data-region='display']" "css_element"
    And I enter "4*2" using the Course Calculator keyboard
    Then the Course Calculator input should have an accessible name and error description
    And the Course Calculator displays should be in order:
      | 3 |
      | 2 |
    And the Course Calculator pending descriptions should be in order:
      | 12.5, Yhteenlasku. |
      | 4, Kertolasku.     |

  @quiz @memoryshortcuts
  Scenario: A learner can calculate during a quiz attempt without initial focus stealing
    Given the following "activities" exist:
      | activity | course  | name          | idnumber | showblocks |
      | quiz     | CALC101 | Practice quiz | q1       | 1          |
    And the following "question categories" exist:
      | contextlevel    | reference | name           |
      | Activity module | q1        | Test questions |
    And the following "questions" exist:
      | questioncategory | qtype     | name |
      | Test questions   | truefalse | TF1  |
      | Test questions   | shortanswer | SA1 |
    And quiz "Practice quiz" contains the following questions:
      | question | page |
      | TF1      | 1    |
      | SA1      | 1    |
    And the following "blocks" exist:
      | blockname         | contextlevel    | reference | pagetypepattern  | defaultregion |
      | course_calculator | Activity module | q1        | mod-quiz-attempt | side-pre      |
    When I am on the "Practice quiz" "quiz activity" page logged in as student1
    And I press "Attempt quiz"
    Then the Course Calculator input should not be focused
    When I press the following buttons in the Course Calculator block:
      | 8 | / | 2 | = |
    Then the Course Calculator display should be "4"
    When I set the focus on the ".block_course_calculator button[data-action='evaluate']" "css_element"
    And I press the enter key
    Then the Course Calculator display should be "2"
    And the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    When I press the space key
    Then the Course Calculator display should be "1"
    And the focused element is ".block_course_calculator button[data-action='evaluate']" "css_element"
    And I should see "The answer is true."
    When I set the focus on the ".que.shortanswer input[type='text']" "css_element"
    And I enter "cSrCsR" using the Course Calculator keyboard
    Then the field with xpath "//div[contains(@class, 'shortanswer')]//input[@type='text']" matches value "cSrCsR"
    And the Course Calculator display should be "1"

  @a11y14
  Scenario: Block regions keep calculator associations and keyboard state separate
    Given the Course Calculator block-region fixture theme is active
    And the following "blocks" exist:
      | blockname         | contextlevel | reference | pagetypepattern | defaultregion | configdata                                                                         |
      | course_calculator | Course       | CALC101   | course-view-*   | side-pre      |                                                                                    |
      | course_calculator | Course       | CALC101   | course-view-*   | side-post     | Tzo4OiJzdGRDbGFzcyI6MTp7czoxNDoiY2FsY3VsYXRvcm1vZGUiO3M6MTA6InNjaWVudGlmaWMiO30= |
    When I am on the "Calculator course" course page logged in as student1
    Then the Course Calculators should have distinct associations in the block-region fixture theme
    And the Course Calculator input should have an accessible name and error description
    And the Course Calculator input should not be focused
    When I set the focus on the ".advanced-calculator[data-mode='basic'] input" "css_element"
    And I enter "8/0" using the Course Calculator keyboard
    And I press the enter key
    Then I should see "Division by zero is not allowed." in the ".advanced-calculator[data-mode='basic'] [role='alert']" "css_element"
    When I set the focus on the ".advanced-calculator[data-mode='scientific'] input" "css_element"
    And I enter "2+3" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator polite statuses should be in order:
      |           |
      | Result: 5 |
    And the "aria-invalid" attribute of ".advanced-calculator[data-mode='basic'] input" "css_element" should contain "true"
    When I press the tab key
    Then the focused element is ".advanced-calculator[data-mode='scientific'] button[data-action='history-clear']" "css_element"
    When I press the shift tab key
    Then the focused element is ".advanced-calculator[data-mode='scientific'] input" "css_element"

  @a11y14
  Scenario: A teacher can dismiss the block editor and replace the calculator through Moodle
    Given I am on the "Calculator course" course page logged in as teacher1
    And I turn editing mode on
    And I add the "Course Calculator" block
    When I open the "Course Calculator" blocks action menu
    And I set the focus on the ".block_course_calculator [data-blockform]" "css_element"
    And I press the enter key
    Then "Calculator mode" "field" should exist
    When I press the escape key
    Then "Calculator mode" "field" should not exist
    When I open the "Course Calculator" blocks action menu
    And I click on "Delete Course Calculator block" "link" in the "Course Calculator" "block"
    And I click on "Delete" "button" in the "Delete block?" "dialogue"
    And I wait to be redirected
    Then "Course Calculator" "block" should not exist
    When I add the "Course Calculator" block
    Then the Course Calculators should have distinct associations in the "boost" theme
    And the Course Calculator input should not be focused
    When I set the focus on the ".block_course_calculator [data-region='display']" "css_element"
    And I enter "8/2" using the Course Calculator keyboard
    And I press the enter key
    Then the Course Calculator display should be "4"
    And I should see "1" node occurrences of type "li" in the ".block_course_calculator ol[data-region='history']" "css_element"
