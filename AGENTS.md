# Course Calculator

When working in MoodleLab, read and follow `/moodle/AGENTS.md` before making changes. If that path is absent, read `/moodle/testing/moodlelab-workflow/AGENTS.md` instead.

- The component is `block_course_calculator`. Deploy its development copy to `moodle/public/blocks/course_calculator` under the selected MoodleLab site.
- For calculator behavior and display changes, select a relevant case from `tests/calculator_display_test.php` and a scenario from `tests/behat/calculator.feature`. Use the isolated runner's JavaScript mode for the browser scenarios.
