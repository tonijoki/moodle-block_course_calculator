# Development and testing

## AMD build

Edit `amd/src/calculator.js` and rebuild the shipped AMD bundle and source map when JavaScript changes. Use the Node version specified by the Moodle checkout. Run these commands from the Moodle checkout root, selecting the build command for your version.

```bash
npm ci
# Moodle 5.1–5.3
npx grunt amd --root=public/blocks/course_calculator
# Moodle 5.0
npx grunt amd --root=blocks/course_calculator
```

To check reproducibility, rebuild with the same Moodle version and dependencies and compare both generated files byte for byte.

## Calculation precision and quiz compatibility

Calculations use JavaScript binary64 numbers. Completed noninteger results display up to ten decimal places, or up to eleven significant digits for very small values. A full copy uses the displayed digits. Both modes retain the underlying result for continuation until the learner edits it. Scientific continuations and percentages write enough digits to preserve precision in the visible expression. Evaluation of an edited expression uses the visible input.

The calculator accepts either decimal separator and uses a point for completed results and full copies in every language. Moodle 5.1.8 quiz attempts showed the following differences.

- **Core question grading.** A decimal-point answer such as `1.25` kept its intended value at final submission in the Numerical, Calculated, Calculated simple and numerical Cloze cases tested in English, Finnish and Swedish. An English Numerical question interpreted `1,25` as `125`. The Finnish and Swedish Numerical cases interpreted both forms as `1.25` at final submission.
- **Immediate feedback and language changes.** In the Finnish and Swedish cases tested, **Check** flagged the point and accepted the comma. Changing the interface language during an attempt could leave the question using the separator saved when the attempt began.
- **STACK.** The parser followed the question's configured separator. With the comma setting, it accepted `1,25` and normalized it to `1.25` for the CAS. With the point setting, it accepted `1.25`. Full CAS grading was outside the scope of these checks.

## Automated tests

Use an isolated Moodle test site. After initializing Moodle's standard PHPUnit environment, run the plugin's English and Finnish rendering tests from the Moodle checkout root.

```bash
vendor/bin/phpunit --filter calculator_display_test
```

### Finnish Behat fixture

Install `fi.zip` for your Moodle series in the Behat site's language directory. The plugin translations provide calculator text, and the core pack makes Finnish available as a Moodle user language. If the Behat site resets its data directory, store the pack outside it, set `$CFG->langotherroot` and allow `langotherroot` in `$CFG->behat_extraallowedsettings` in the test site's configuration. If you add the pack after initializing Behat, reset the test site's string caches and confirm Finnish is available before running the suite. [Moodle 5.2 language packs](https://download.moodle.org/langpack/5.2/)

Set `BEHAT_CONFIG` to the generated Behat configuration file and use an available browser profile. From the Moodle checkout root, run the tagged plugin suite.

```bash
vendor/bin/behat --config "$BEHAT_CONFIG" --profile=chrome --tags=@block_course_calculator
```

### Hosted CI

Moodle Plugin CI runs quality checks, PHPUnit and Behat on Moodle 5.0–5.3. The two-block integration scenario uses Classic on Moodle 5.0–5.2 and Boost on Moodle 5.3, where Classic is no longer bundled. Both fixtures verify the same block association and accessibility behavior. See the workflow for tooling, fixture setup and checks. [Workflow configuration](../.github/workflows/moodle-plugin-ci.yml)

## Manual release smoke checks

- **Accessibility.** Check visible focus, caret placement, zoom, Tab order and Enter/Space activation in both modes. With a screen reader, check labels, results, errors, DEG/RAD pressed states and history.
- **Basic memory.** With NVDA or Narrator, focus the display and check the C, S and R instructions. Tab from M− to MS and check its name, visible focus and Enter and Space activation. Store a negative decimal, replace it with a result and check that each action announces the value once. Clear with C and recall with R. Check the empty memory message after MC and the error message when storing invalid text. Repeat in English and Finnish.
- **Scientific memory.** With the display focused, type `cos(0)`, `sin(30)` and `sqrt(81)` and check that all letters enter the expression. Tab from M− to MS and check the name, focus and single announcement on activation. Press Esc, type `sqrt(`, recall with MR and finish the expression. Check that an incomplete draft reports an error and leaves memory intact.
- **Safe Exam Browser.** In a test quiz with blocks enabled, check calculation, error recovery and returning focus to the quiz. Check that keyboard navigation, zoom and clipboard behavior follow the configured restrictions. Type C, S and R in a short-answer field, then use the same keys in the Basic display. Verify that the answer stays intact and that the shortcuts affect only the focused calculator. Repeat with the supported screen reader and check that focus can leave the block in both directions.

The [changelog](../CHANGELOG.md#v200-build-2026121701) records release verification and remaining coverage limits.

## Future Scientific calculator improvements

Consider Abicus as a reference when reviewing Scientific expression entry and function controls. [Abicus project](https://github.com/digabi/abicus)

## Future test maintenance

- Move arithmetic-heavy Behat examples to JavaScript tests of the production functions. Start with reference values, power and parser boundaries, trigonometry and percentage variants. Preserve each expected value, error and tolerance. Keep browser coverage of rendering, editing, recovery, memory, history, localization, accessibility and quiz integration.
- Consolidate repeated power and tangent examples in `regressions.feature` with the dedicated feature files while preserving distinct expressions and the stronger browser assertions.
- Use exact display assertions where spacing or decimal formatting matters. Validate the full numeric string before approximate comparison, keep explicit nonzero checks for very small results and distinguish synthetic paste from keyboard input in step names.
