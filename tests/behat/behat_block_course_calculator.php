<?php
// This file is part of Moodle - http://moodle.org/
//
// Moodle is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Moodle is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Moodle.  If not, see <http://www.gnu.org/licenses/>.

/**
 * Behat steps for block_course_calculator.
 *
 * @package    block_course_calculator
 * @category   test
 * @copyright  2024 Toni Jokinen, University of Helsinki
 * @license    http://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */

require_once(__DIR__ . '/../../../../lib/behat/behat_base.php');

/**
 * Behat steps for the Course Calculator block.
 */
class behat_block_course_calculator extends behat_base {
    /**
     * Return the outer Moodle block element.
     *
     * @return \Behat\Mink\Element\NodeElement
     */
    protected function get_block_element() {
        $block = $this->find('css', '.block_course_calculator');
        if (!$block) {
            throw new \Exception('Course Calculator block was not found on the page.');
        }

        return $block;
    }

    /**
     * Build a safe XPath string literal.
     *
     * @param string $value
     * @return string
     */
    protected function xpath_literal(string $value): string {
        if (strpos($value, "'") === false) {
            return "'" . $value . "'";
        }

        if (strpos($value, '"') === false) {
            return '"' . $value . '"';
        }

        $parts = explode("'", $value);
        return "concat('" . implode("', \"'\", '", $parts) . "')";
    }

    /**
     * Get current block instance id.
     *
     * @return int
     */
    protected function get_block_instance_id(): int {
        $block = $this->get_block_element();
        $id = (string)$block->getAttribute('id');

        if (preg_match('/inst(\d+)/', $id, $matches)) {
            return (int)$matches[1];
        }

        throw new \Exception('Could not determine Course Calculator block instance id.');
    }

    /**
     * Save block instance configuration and reload the page.
     *
     * @param array $changes
     * @return void
     */
    protected function update_block_config(array $changes): void {
        global $DB;

        $instanceid = $this->get_block_instance_id();
        $instance = $DB->get_record('block_instances', ['id' => $instanceid], '*', MUST_EXIST);
        $block = block_instance($instance->blockname, $instance);

        $config = empty($block->config) ? new stdClass() : clone $block->config;
        foreach ($changes as $key => $value) {
            $config->{$key} = $value;
        }

        $block->instance_config_save($config);
        $this->getSession()->reload();
    }

    /**
     * Click a calculator button by visible label.
     *
     * @param string $label
     * @return void
     */
    protected function press_button(string $label): void {
        $button = null;
        $functionlabels = ['sin', 'cos', 'tan', 'asin', 'acos', 'atan', 'ln', 'log', 'exp', 'abs', 'pow'];
        $buttonvalue = in_array($label, $functionlabels, true) ? $label . '(' : $label;

        if ($label === '=') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="evaluate"]'
            );
        } else if ($label === 'C') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="clear"]'
            );
        } else if ($label === 'DEL') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="backspace"]'
            );
        } else if ($label === 'CE') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="clear-entry"]'
            );
        } else if ($label === '%') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="percent"]'
            );
        } else if ($label === 'MC') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="memory-clear"]'
            );
        } else if ($label === 'MR') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="memory-recall"]'
            );
        } else if ($label === 'MS') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="memory-store"]'
            );
        } else if ($label === 'M+') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="memory-add"]'
            );
        } else if ($label === 'M-') {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-action="memory-subtract"]'
            );
        } else {
            $button = $this->find(
                'css',
                '.block_course_calculator .advanced-calculator button[data-value="' . addslashes($buttonvalue) . '"]'
            );
        }

        if (!$button) {
            $button = $this->find(
                'xpath',
                '//div[contains(@class,"block_course_calculator")]' .
                '//div[contains(@class,"advanced-calculator")]' .
                '//button[normalize-space(.)=' . $this->xpath_literal($label) . ']'
            );
        }

        if (!$button) {
            throw new \Exception('Calculator button not found: ' . $label);
        }

        $button->click();
    }

    /**
     * Set the block calculator mode.
     *
     * @Given /^the Course Calculator block mode is "([^"]*)"$/
     * @param string $mode
     * @return void
     */
    public function the_course_calculator_block_mode_is(string $mode): void {
        $allowed = ['basic', 'scientific'];
        if (!in_array($mode, $allowed, true)) {
            throw new \Exception('Unsupported calculator mode: ' . $mode);
        }

        $this->update_block_config(['calculatormode' => $mode]);
    }

    /**
     * Press a button in the calculator block.
     *
     * @When /^I press "([^"]*)" in the Course Calculator block$/
     * @param string $label
     * @return void
     */
    public function i_press_in_the_course_calculator_block(string $label): void {
        $this->press_button($label);
    }

    /**
     * Press several buttons in order.
     *
     * @When /^I press the following buttons in the Course Calculator block:$/
     * @param \Behat\Gherkin\Node\TableNode $table
     * @return void
     */
    public function i_press_the_following_buttons_in_the_course_calculator_block(\Behat\Gherkin\Node\TableNode $table): void {
        foreach ($table->getRows() as $row) {
            foreach ($row as $label) {
                $this->press_button(trim($label));
            }
        }
    }

    /**
     * Send browser keys to the focused element, using the numeric keypad for arithmetic operators.
     *
     * @When /^I enter "([^"]*)" using the Course Calculator keyboard$/
     * @param string $keys Keys to send without changing focus
     */
    public function i_enter_using_the_course_calculator_keyboard(string $keys): void {
        $numpad = [
            '+' => behat_keys::ADD,
            '-' => behat_keys::SUBTRACT,
            '*' => behat_keys::MULTIPLY,
            '/' => behat_keys::DIVIDE,
        ];
        $session = $this->getSession();
        self::require_javascript_in_session($session);
        self::type_keys($session, array_map(static fn(string $key): string => $numpad[$key] ?? $key, str_split($keys)));
    }

    /**
     * Check cancellation without triggering browser navigation, saving or clipboard shortcuts.
     *
     * @Then /^the Course Calculator should only consume unmodified shortcut keys outside composition$/
     */
    public function the_course_calculator_should_respect_keyboard_modifiers(): void {
        $this->getSession()->executeScript(<<<'JS'
const input = document.activeElement;
const press = (key, options = {}) => !input.dispatchEvent(new KeyboardEvent('keydown', {
    key, bubbles: true, cancelable: true, ...options,
}));
for (const key of ['c', 's', 'r']) {
    for (const options of [{ctrlKey: true}, {altKey: true}, {metaKey: true}, {ctrlKey: true, altKey: true},
        {isComposing: true}, {keyCode: 229}]) {
        if (press(key, options)) {
            throw new Error('Unexpected cancellation of ' + key + ' with ' + JSON.stringify(options));
        }
    }
    input.dispatchEvent(new CompositionEvent('compositionstart'));
    const cancelled = press(key);
    input.dispatchEvent(new CompositionEvent('compositionend'));
    if (cancelled || !press(key, {repeat: true})) {
        throw new Error('Unexpected composition or repeat handling for ' + key);
    }
}
if (press('x')) {
    throw new Error('The calculator swallowed an unrelated key');
}
JS);
    }

    /**
     * Require the local Finnish language pack without starting a download.
     *
     * @Given /^the Finnish language pack is available locally$/
     */
    public function the_finnish_language_pack_is_available_locally(): void {
        if (!array_key_exists('fi', get_string_manager()->get_list_of_translations())) {
            throw new \RuntimeException('Install the Finnish language pack locally before running this scenario.');
        }
    }

    /**
     * Type an expression into the calculator display.
     *
     * @When /^I type "([^"]*)" in the Course Calculator block$/
     * @param string $expression
     * @return void
     */
    public function i_type_in_the_course_calculator_block(string $expression): void {
        $display = $this->find('css', '.block_course_calculator [data-region="display"]');
        if (!$display) {
            throw new \Exception('Calculator display was not found.');
        }

        $escaped = json_encode($expression);
        $this->getSession()->executeScript(
            "var input = document.querySelector('.block_course_calculator [data-region=\"display\"]');" .
            "input.focus();" .
            "input.setSelectionRange(0, input.value.length);" .
            "var event = new Event('paste', {bubbles: true, cancelable: true});" .
            "Object.defineProperty(event, 'clipboardData', {" .
            "value: {getData: function(type) {return type === 'text/plain' ? " . $escaped . " : '';}}" .
            "});" .
            "input.dispatchEvent(event);"
        );
    }

    /**
     * Set the display through its DOM property without dispatching an input event.
     *
     * @When /^the Course Calculator display value changes to "([^"]*)" without an input event$/
     * @param string $expression Text to put in the display
     */
    public function the_course_calculator_display_value_changes_without_input(string $expression): void {
        $this->find('css', '.block_course_calculator [data-region="display"]');
        $this->getSession()->executeScript(
            'document.querySelector(\'.block_course_calculator [data-region="display"]\').value = ' .
                json_encode($expression) . ';'
        );
    }

    /**
     * Paste into the focused display without selecting its current contents.
     *
     * @When /^I paste "([^"]*)" at the cursor in the Course Calculator block$/
     * @param string $expression
     * @return void
     */
    public function i_paste_at_cursor_in_the_course_calculator_block(string $expression): void {
        $escaped = json_encode($expression);
        $this->getSession()->executeScript(
            "var input = document.querySelector('.block_course_calculator [data-region=\"display\"]');" .
            "input.focus();" .
            "var event = new Event('paste', {bubbles: true, cancelable: true});" .
            "Object.defineProperty(event, 'clipboardData', {" .
            "value: {getData: function(type) {return type === 'text/plain' ? " . $escaped . " : '';}}" .
            "});" .
            "input.dispatchEvent(event);"
        );
    }

    /**
     * Insert replacement text through the browser's editing command, without a calculator keydown.
     *
     * @When /^I replace the Course Calculator display with "([^"]*)" using native text input$/
     * @param string $text
     * @return void
     */
    public function i_replace_the_course_calculator_display_using_native_input(string $text): void {
        $this->getSession()->executeScript(
            "var input = document.querySelector('.block_course_calculator [data-region=\"display\"]');" .
            "input.focus();" .
            "input.select();" .
            "if (!document.execCommand('insertText', false, " . json_encode($text) . ")) {" .
            "throw new Error('The browser could not insert replacement text.');" .
            "}"
        );
    }

    /**
     * Verify the calculator's copy handler for the current browser selection.
     *
     * @Then /^the Course Calculator copy data should be "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_copy_data_should_be(string $expected): void {
        $actual = $this->getSession()->evaluateScript(
            "(function() {" .
            "var input = document.querySelector('.block_course_calculator [data-region=\"display\"]');" .
            "var copied = null;" .
            "var event = new Event('copy', {bubbles: true, cancelable: true});" .
            "Object.defineProperty(event, 'clipboardData', {" .
            "value: {setData: function(type, text) {if (type === 'text/plain') {copied = text;}}}" .
            "});" .
            "input.dispatchEvent(event);" .
            "return copied;" .
            "})()"
        );
        if ($actual !== $expected) {
            throw new \Exception('Expected calculator copy data ' . json_encode($expected) . ' but got ' . json_encode($actual));
        }
    }

    /**
     * Simulate the event order where the IME key arrives after compositionend.
     *
     * @When /^I simulate committing "([^"]*)" with the late IME key "(Enter|Escape)" in the Course Calculator block$/
     * @param string $expression
     * @param string $key
     * @return void
     */
    public function i_simulate_a_late_ime_key(string $expression, string $key): void {
        $this->getSession()->executeScript(
            "var input = document.querySelector('.block_course_calculator [data-region=\"display\"]');" .
            "input.focus();" .
            "input.dispatchEvent(new CompositionEvent('compositionstart'));" .
            "input.value = " . json_encode($expression) . ";" .
            "input.dispatchEvent(new CompositionEvent('compositionend', {data: input.value}));" .
            "input.dispatchEvent(new KeyboardEvent('keydown', {" .
            "key: " . json_encode($key) . ", keyCode: 229, bubbles: true, cancelable: true}));"
        );
    }

    /**
     * Check display value.
     *
     * @Then /^the Course Calculator display should be "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_display_should_be(string $expected): void {
        $display = $this->find('css', '.block_course_calculator [data-region="display"]');
        if (!$display) {
            throw new \Exception('Calculator display was not found.');
        }

        $actual = (string)$display->getValue();
        if ($this->normalise_calculator_text($actual) !== $this->normalise_calculator_text($expected)) {
            throw new \Exception('Expected calculator display "' . $expected . '" but found "' . $actual . '".');
        }
    }

    /**
     * Check the text written to the polite status region.
     *
     * @Then /^the Course Calculator should announce "([^"]*)"$/
     * @Then /^the Course Calculator polite status should be "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_should_announce(string $expected): void {
        $escaped = json_encode($expected);
        $selector = json_encode('.block_course_calculator [data-region="announcement"]');
        $this->getSession()->wait(
            1000,
            "(function() { var node = document.querySelector(" . $selector . "); " .
                "return node && node.textContent === " . $escaped . "; })()"
        );
        $announcement = $this->find('css', '.block_course_calculator [data-region="announcement"]');
        if (!$announcement || trim($announcement->getText()) !== $expected) {
            throw new \Exception('The calculator polite status did not contain the expected text.');
        }
    }

    /**
     * Record each nonempty DOM insertion into the first calculator's polite region.
     *
     * @Given /^I record Course Calculator status messages$/
     */
    public function i_record_course_calculator_status_messages(): void {
        $this->getSession()->executeScript(<<<'JS'
const node = document.querySelector('.block_course_calculator [data-region="announcement"]');
window.courseCalculatorStatusObserver?.disconnect();
window.courseCalculatorStatusMessages = [];
window.courseCalculatorStatusObserver = new MutationObserver(records => {
    for (const record of records) {
        for (const added of record.addedNodes) {
            if (added.textContent) {
                window.courseCalculatorStatusMessages.push(added.textContent);
            }
        }
    }
});
window.courseCalculatorStatusObserver.observe(node, {childList: true});
JS);
    }

    /**
     * Activate buttons in one browser task so no scheduled status can run between actions.
     *
     * @When /^I activate the following Course Calculator actions in one browser task:$/
     * @param \Behat\Gherkin\Node\TableNode $table Action and optional button value
     */
    public function i_activate_course_calculator_actions_in_one_browser_task(\Behat\Gherkin\Node\TableNode $table): void {
        $actions = json_encode($table->getRows(), JSON_THROW_ON_ERROR);
        $this->getSession()->executeScript('const actions = ' . $actions . ';' . <<<'JS'
const calculator = document.querySelector('.block_course_calculator .advanced-calculator');
const buttons = Array.from(calculator.querySelectorAll('button[data-action]'));
for (const [action, value = ''] of actions) {
    const button = buttons.find(candidate => candidate.dataset.action === action && (candidate.dataset.value || '') === value);
    if (!button) {
        throw new Error(`Missing calculator button for ${action} ${value}`);
    }
    button.click();
}
JS);
    }

    /**
     * Compare all recorded status insertions after the scheduled updates have had time to run.
     *
     * @Then /^the recorded Course Calculator status messages should be:$/
     * @param \Behat\Gherkin\Node\TableNode $table Expected messages, with an empty row for silence
     */
    public function the_recorded_course_calculator_status_messages_should_be(\Behat\Gherkin\Node\TableNode $table): void {
        $session = $this->getSession();
        // Schedule the barrier after the actions and after the live-region timers' delay.
        $session->executeScript(
            'window.courseCalculatorStatusSettled = false;' .
            'setTimeout(() => { window.courseCalculatorStatusSettled = true; }, 150);'
        );
        if (!$session->wait(3000, 'window.courseCalculatorStatusSettled')) {
            throw new \Exception('The calculator status observation did not finish.');
        }
        $actual = json_decode($session->evaluateScript('JSON.stringify(window.courseCalculatorStatusMessages)'), true);
        $messages = array_column($table->getRows(), 0);
        $expected = array_values(array_filter($messages, static fn(string $message): bool => $message !== ''));
        if ($actual !== $expected) {
            throw new \Exception('Expected status updates ' . json_encode($expected) . ' but recorded ' . json_encode($actual));
        }
    }

    /**
     * Check that the polite region of each instance contains its own status.
     *
     * @Then /^the Course Calculator polite statuses should be in order:$/
     * @param \Behat\Gherkin\Node\TableNode $table Expected text by instance
     */
    public function the_course_calculator_polite_statuses_should_be_in_order(\Behat\Gherkin\Node\TableNode $table): void {
        $expected = array_column($table->getRows(), 0);
        $script = <<<'JS'
JSON.stringify(Array.from(document.querySelectorAll('.block_course_calculator [data-region="announcement"]'),
    node => node.textContent))
JS;
        $session = $this->getSession();
        $session->wait(1000, '(' . $script . ') === ' . json_encode(json_encode($expected)));
        $actual = json_decode($session->evaluateScript($script), true);
        if ($actual !== $expected) {
            throw new \Exception('The calculator status text did not match the expected text by instance.');
        }
    }

    /**
     * Check the native label and the descriptions for every calculator on the page.
     *
     * @Then /^the Course Calculator input should have an accessible name and error description$/
     * @return void
     */
    public function the_course_calculator_input_should_have_an_accessible_name_and_error_description(): void {
        $script = <<<'JS'
(function() {
    const calculators = Array.from(document.querySelectorAll('.block_course_calculator .advanced-calculator'));
    return calculators.length > 0 && calculators.every(calculator => {
        const input = calculator.querySelector('[data-region="display"]');
        const hint = calculator.querySelector('.advanced-calculator__hint');
        const error = calculator.querySelector('[data-region="error"]');
        const pending = calculator.querySelector('[data-region="pending-operation"]');
        if (!input || !hint || !error || !input.id || document.getElementById(input.id) !== input) {
            return false;
        }
        const basic = calculator.dataset.mode === 'basic';
        if (basic !== Boolean(pending) || (pending && (!pending.hidden || pending.hasAttribute('tabindex') ||
                pending.hasAttribute('aria-live') || pending.hasAttribute('role')))) {
            return false;
        }
        const label = input.labels[0];
        const descriptions = (input.getAttribute('aria-describedby') || '').trim().split(/\s+/);
        const targets = basic ? [error, pending, hint] : [error, hint];
        return input.labels.length === 1 && calculator.contains(label) && label.textContent.trim() !== '' &&
            label.getClientRects().length > 0 && getComputedStyle(label).visibility === 'visible' &&
            !input.hasAttribute('aria-label') && !input.hasAttribute('aria-labelledby') &&
            descriptions.length === targets.length &&
            targets.every((target, index) => document.getElementById(descriptions[index]) === target) &&
            hint.textContent.trim() !== '' &&
            error === input.nextElementSibling && error.getAttribute('role') === 'alert' &&
            error.getAttribute('aria-live') === 'assertive' && getComputedStyle(error).display !== 'none';
    });
})()
JS;
        if (!$this->getSession()->evaluateScript($script)) {
            throw new \Exception('A calculator input has an incorrect visible label or description association.');
        }
    }

    /**
     * Choose the bundled theme for the block-region integration scenario.
     *
     * @return string Theme name
     */
    private function get_block_region_fixture_theme(): string {
        global $CFG;

        return (int)$CFG->branch >= 503 ? 'boost' : 'classic';
    }

    /**
     * Set the theme for the two-block integration scenario.
     *
     * @Given /^the Course Calculator block-region fixture theme is active$/
     */
    public function the_course_calculator_block_region_fixture_theme_is_active(): void {
        set_config('theme', $this->get_block_region_fixture_theme());
    }

    /**
     * Verify each rendered calculator is associated with its own Moodle block and history headings.
     *
     * @Then /^the Course Calculators should have distinct associations in the "(boost|classic)" theme$/
     * @Then /^the Course Calculators should have distinct associations in the block-region fixture theme$/
     * @param string|null $theme Explicit theme or the bundled theme used by the region fixture
     */
    public function the_course_calculators_should_have_distinct_associations(?string $theme = null): void {
        $theme ??= $this->get_block_region_fixture_theme();
        $script = <<<'JS'
(theme => {
    const calculators = [...document.querySelectorAll('.block_course_calculator .advanced-calculator')];
    const ids = [...document.querySelectorAll('[id]')].map(element => element.id);
    const unique = id => id && ids.indexOf(id) === ids.lastIndexOf(id) && ids.includes(id);
    const stylesheet = [...document.styleSheets].some(sheet => sheet.href?.includes(`/theme/styles.php/${theme}/`));
    return stylesheet && calculators.length > 0 && calculators.every(calculator => {
        const block = calculator.closest('.block_course_calculator');
        const blockHeading = block.querySelector('h3.card-title');
        const history = calculator.querySelector('ol[data-region="history"]');
        const historyHeading = calculator.querySelector('h4.advanced-calculator__history-title');
        return blockHeading?.textContent.trim() && unique(blockHeading.id) &&
            block.getAttribute('aria-labelledby') === blockHeading.id &&
            historyHeading?.textContent.trim() && unique(historyHeading.id) &&
            history?.getAttribute('aria-labelledby') === historyHeading.id &&
            unique(calculator.id) && [...calculator.querySelectorAll('[id]')].every(element => unique(element.id)) &&
            calculator.querySelectorAll('[role="alert"][aria-live="assertive"]').length === 1 &&
            calculator.querySelectorAll('[role="status"][aria-live="polite"]').length === 1;
    });
})
JS;
        if (!$this->getSession()->evaluateScript($script . '(' . json_encode($theme) . ')')) {
            throw new \Exception('The expected theme or a unique calculator block, heading or live region association is missing.');
        }
    }

    /**
     * Check the text referenced by each Basic calculator's pending operation description.
     *
     * @Then /^the Course Calculator pending descriptions should be in order:$/
     * @param \Behat\Gherkin\Node\TableNode $table Expected text by instance
     */
    public function the_course_calculator_pending_descriptions_should_be_in_order(\Behat\Gherkin\Node\TableNode $table): void {
        $script = <<<'JS'
JSON.stringify(Array.from(document.querySelectorAll('.block_course_calculator .advanced-calculator[data-mode="basic"]'),
    calculator => calculator.querySelector('[data-region="pending-operation"]')?.textContent ?? null))
JS;
        $actual = json_decode($this->getSession()->evaluateScript($script), true);
        $expected = array_column($table->getRows(), 0);
        if ($actual !== $expected) {
            throw new \Exception('Expected pending descriptions ' . json_encode($expected) . ' but found ' . json_encode($actual));
        }
    }

    /**
     * Check that an invalid expression is linked to its announced error.
     *
     * @Then /^the Course Calculator input should be marked invalid with an error message$/
     * @return void
     */
    public function the_course_calculator_input_should_be_marked_invalid_with_an_error_message(): void {
        $this->getSession()->wait(
            1000,
            "(function() { var node = document.querySelector('.block_course_calculator [data-region=\"error\"]'); " .
                "return node && node.textContent.length > 0; })()"
        );
        $input = $this->find('css', '.block_course_calculator [data-region="display"]');
        $error = $this->find('css', '.block_course_calculator [data-region="error"]');
        if (!$input || $input->getAttribute('aria-invalid') !== 'true' || !$error || !$error->getText()) {
            throw new \Exception('The invalid calculation is not programmatically associated with its error.');
        }
    }

    /**
     * Exercise dark theme colors, with or without Bootstrap's optional color properties.
     *
     * @When /^I use the "(dark|dark fallback)" calculator contrast fixture$/
     * @param string $palette Dark contrast fixture to apply to this page
     */
    public function i_use_the_calculator_contrast_fixture(string $palette): void {
        $this->getSession()->executeScript(<<<'JS'
document.documentElement.dataset.bsTheme = 'dark';
document.documentElement.style.colorScheme = 'dark';
JS);
        if ($palette === 'dark fallback') {
            $this->getSession()->executeScript(<<<'JS'
const calculator = document.querySelector('.block_course_calculator .advanced-calculator');
const properties = ['--bs-border-color', '--bs-secondary-color', '--bs-tertiary-bg', '--bs-secondary-bg',
    '--bs-body-color', '--bs-secondary-text-emphasis', '--bs-link-color', '--bs-link-hover-color',
    '--bs-danger-text-emphasis', '--bs-body-bg', '--bs-danger-bg-subtle', '--bs-primary-bg-subtle'];
for (const property of properties) {
    calculator.style.setProperty(property, 'initial');
}
JS);
        }
    }

    /**
     * Check rendered text, essential control boundaries, the selected checkmark or keyboard focus.
     *
     * @Then /^the Course Calculator (text|control|Equals hover|keyboard focus) contrast should meet WCAG AA$/
     * @Then /^the Course Calculator (text|control) contrast should meet WCAG AA in (basic|scientific) mode$/
     * @Then /^the Course Calculator (Equals hover|keyboard focus) contrast should meet WCAG AA in (basic|scientific) mode$/
     * @param string $scope Contrast check to perform
     * @param string|null $mode Calculator mode to check on a page with multiple instances
     */
    public function the_course_calculator_contrast_should_meet_wcag_aa(string $scope, ?string $mode = null): void {
        $session = $this->getSession();
        $settled = $session->wait(1500, <<<'JS'
document.querySelector('.block_course_calculator .advanced-calculator').getAnimations({subtree: true})
    .every(animation => animation.playState !== 'running' ||
        !['background-color', 'border-color'].includes(animation.transitionProperty))
JS);
        if (!$settled) {
            throw new \Exception('Calculator color transitions did not settle.');
        }

        $script = <<<'JS'
((scope, mode) => {
    const selector = '.block_course_calculator .advanced-calculator';
    const calculator = document.querySelector(mode ? selector + `[data-mode="${mode}"]` : selector);
    const transparent = [0, 0, 0, 0];
    const context = document.createElement('canvas').getContext('2d', {willReadFrequently: true});
    const rgba = value => {
        const rgb = value.match(/^rgba?\(([\d.]+), ([\d.]+), ([\d.]+)(?:, ([\d.]+))?\)$/);
        if (rgb) {
            return [Number(rgb[1]), Number(rgb[2]), Number(rgb[3]), Number(rgb[4] ?? 1)];
        }
        context.clearRect(0, 0, 1, 1);
        context.fillStyle = value;
        context.fillRect(0, 0, 1, 1);
        const [r, g, b, alpha] = context.getImageData(0, 0, 1, 1).data;
        return [r, g, b, alpha / 255];
    };
    const overlay = (top, bottom) => {
        const remaining = bottom[3] * (1 - top[3]);
        const alpha = top[3] + remaining;
        return alpha === 0 ? [...transparent] : [
            ...top.slice(0, 3).map((value, i) => (value * top[3] + bottom[i] * remaining) / alpha), alpha,
        ];
    };

    const probe = document.createElement('span');
    probe.style.cssText = 'background: Canvas; position: absolute';
    document.body.append(probe);
    const pageCanvas = rgba(getComputedStyle(probe).backgroundColor);
    probe.remove();

    const paint = (element, color = [...transparent]) => {
        for (let node = element; node; node = node.parentElement) {
            const css = getComputedStyle(node);
            if (css.backgroundImage !== 'none') {
                throw new Error(`Contrast fixture requires a solid background at ${node.className}`);
            }
            color = overlay(color, rgba(css.backgroundColor));
            color[3] *= Number(css.opacity);
        }
        return overlay(color, pageCanvas);
    };
    const luminance = color => {
        const [r, g, b] = color.slice(0, 3).map(value => {
            const channel = value / 255;
            return channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4;
        });
        return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    };
    const contrast = (a, b) => {
        const [low, high] = [luminance(a), luminance(b)].sort((x, y) => x - y);
        return (high + 0.05) / (low + 0.05);
    };
    const label = node => node.dataset.region || node.textContent.trim() || node.className;
    const text = node => {
        const css = getComputedStyle(node);
        const large = parseFloat(css.fontSize) >= (Number(css.fontWeight) >= 700 ? 56 / 3 : 24);
        return {label: label(node), ratio: contrast(paint(node, rgba(css.color)), paint(node)), minimum: large ? 3 : 4.5};
    };

    let results;
    if (scope === 'text') {
        const selectors = 'label, input, button, .advanced-calculator__mode, .advanced-calculator__hint, ' +
            '[data-region="operation"], [data-region="error"], .advanced-calculator__history-title, ' +
            '.advanced-calculator__history-expression, .advanced-calculator__history-result';
        const visible = node => !node.matches(':disabled') && getComputedStyle(node).visibility === 'visible' &&
            node.getClientRects().length > 0 && (node.matches('input') || node.textContent.trim() !== '');
        results = Array.from(calculator.querySelectorAll(selectors)).filter(visible).map(text);
    } else if (scope === 'control') {
        // Clear history is identified by its text. The other controls need a visible boundary or fill.
        const controls = calculator.querySelectorAll('input, button:not(:disabled):not([data-action="history-clear"])');
        results = Array.from(controls, node => {
            const css = getComputedStyle(node);
            const adjacent = paint(node.parentElement);
            const border = parseFloat(css.borderTopWidth) > 0 ? contrast(paint(node, rgba(css.borderTopColor)), adjacent) : 1;
            return {label: `${label(node)} boundary`, ratio: Math.max(border, contrast(paint(node), adjacent)), minimum: 3};
        });
        if (calculator.dataset.mode === 'scientific') {
            const check = calculator.querySelector('[aria-pressed="true"] > .advanced-calculator__angle-check');
            const css = getComputedStyle(check);
            const visible = css.visibility === 'visible' && parseFloat(css.borderRightWidth) > 0;
            results.push({label: `${label(check.parentElement)} checkmark`, minimum: 3,
                ratio: visible ? contrast(paint(check, rgba(css.borderRightColor)), paint(check)) : 1});
        }
    } else if (scope === 'Equals hover') {
        const equals = calculator.querySelector('[data-action="evaluate"]:hover');
        if (!equals) {
            throw new Error('The pointer is not hovering over Equals');
        }
        results = [text(equals)];
    } else {
        const node = document.activeElement;
        if (!calculator.contains(node) || !node.matches(':focus-visible')) {
            throw new Error('Calculator keyboard focus is not visible');
        }
        const css = getComputedStyle(node);
        const adjacent = paint(node.parentElement);
        const visible = css.outlineStyle !== 'none' && parseFloat(css.outlineWidth) > 0;
        results = [{label: `${label(node)} outline`, minimum: 3,
            ratio: visible ? contrast(paint(node.parentElement, rgba(css.outlineColor)), adjacent) : 1}, text(node)];
    }
    return JSON.stringify(results);
})
JS;
        $arguments = json_encode($scope) . ', ' . json_encode($mode);
        $results = json_decode($session->evaluateScript($script . '(' . $arguments . ')'), true);
        if (!$results) {
            throw new \Exception('Could not calculate calculator ' . $scope . ' contrast.');
        }
        foreach ($results as $result) {
            if ($result['ratio'] < $result['minimum']) {
                throw new \Exception(sprintf(
                    '%s contrast was %.2f:1 (required %.1f:1).',
                    $result['label'],
                    $result['ratio'],
                    $result['minimum'],
                ));
            }
        }
    }

    /**
     * Check the rendered pointer targets in the open block drawer.
     *
     * @Then /^the Course Calculator pointer targets should meet WCAG 2\.5\.8$/
     */
    public function the_course_calculator_pointer_targets_should_meet_wcag(): void {
        $session = $this->getSession();
        $drawer = 'document.querySelector("#theme_boost-drawers-blocks")';
        if (!$session->evaluateScript("$drawer.classList.contains('show')")) {
            $this->find('css', '.drawer-toggler button[data-target="theme_boost-drawers-blocks"]')->click();
        }
        $draweropen = "$drawer.classList.contains('show') && " .
            "$drawer.getBoundingClientRect().right <= window.innerWidth && document.fonts.status === 'loaded'";
        if (!$session->wait(2000, $draweropen)) {
            throw new \Exception('The block drawer did not finish opening.');
        }

        $failures = $session->evaluateScript(<<<'JS'
return (() => {
    const calculators = [...document.querySelectorAll('#theme_boost-drawers-blocks .block_course_calculator .advanced-calculator')];
    if (!calculators.length || calculators.some(calculator =>
        !calculator.querySelector('button[data-action="history-clear"]') || !calculator.querySelector('input'))) {
        return ['Calculator pointer targets were not rendered.'];
    }

    const targets = calculators.flatMap(calculator => [...calculator.querySelectorAll('button, input')]);
    const neighbors = [...document.querySelectorAll('button, input, a[href], select, textarea, [role="button"], [role="link"]')];
    const minimum = 24;
    const radius = minimum / 2;
    const center = rect => [(rect.left + rect.right) / 2, (rect.top + rect.bottom) / 2];
    const bounds = node => node.getBoundingClientRect();
    const hittable = (node, x, y) => node.contains(document.elementFromPoint(x, y));
    const failures = [];
    for (const target of targets) {
        target.scrollIntoView({block: 'center', inline: 'nearest', behavior: 'instant'});
        const rect = bounds(target);
        const [x, y] = center(rect);
        const name = target.dataset.action || target.dataset.region;
        const details = `${name} ${target.textContent.trim()} (${rect.width} × ${rect.height} CSS px)`;
        if (!hittable(target, x, y)) {
            failures.push(`${details} has an obscured or offscreen center`);
            continue;
        }

        // Check a centered 24 px square just inside its edges to avoid boundary rounding in browser hit tests.
        const offsets = [-radius + 0.1, radius - 0.1];
        const fitsSquare = rect.width >= minimum && rect.height >= minimum &&
            offsets.every(dx => offsets.every(dy => hittable(target, x + dx, y + dy)));
        for (const neighbor of neighbors) {
            if (target === neighbor || target.contains(neighbor) || neighbor.contains(target)) {
                continue;
            }
            const other = bounds(neighbor);
            const [otherX, otherY] = center(other);
            if (!other.width || !other.height ||
                    (!neighbor.closest('.advanced-calculator') && !hittable(neighbor, otherX, otherY))) {
                continue;
            }

            const dx = Math.max(other.left - x, x - other.right, 0);
            const dy = Math.max(other.top - y, y - other.bottom, 0);
            const overlaps = Math.min(rect.right, other.right) > Math.max(rect.left, other.left) &&
                Math.min(rect.bottom, other.bottom) > Math.max(rect.top, other.top);
            // An undersized target's circle must clear other targets and their undersized circles.
            const otherSmall = other.width < minimum || other.height < minimum;
            const circleIntersects = Math.hypot(dx, dy) < radius ||
                (otherSmall && Math.hypot(x - otherX, y - otherY) < minimum);
            if (overlaps || (!fitsSquare && circleIntersects)) {
                const label = neighbor.dataset.action || neighbor.dataset.region || neighbor.tagName;
                failures.push(`${details} overlaps or has insufficient spacing from ${label} ${neighbor.textContent.trim()}`);
            }
        }
    }
    return failures;
})()
JS);
        if ($failures) {
            throw new \Exception(implode(PHP_EOL, $failures));
        }
    }

    /**
     * Simulate text-only enlargement by doubling each rendered font size in place.
     *
     * @When /^I double the rendered text size in the Course Calculators$/
     */
    public function i_double_the_rendered_calculator_text_size(): void {
        $this->getSession()->executeScript(<<<'JS'
const elements = [...document.querySelectorAll('.advanced-calculator, .advanced-calculator *')];
const sizes = elements.map(element => parseFloat(getComputedStyle(element).fontSize));
elements.forEach((element, index) => {
    element.style.fontSize = `${2 * sizes[index]}px`;
});
JS);
    }

    /**
     * Assert that the page, drawer and calculator reflow around their rendered contents.
     *
     * @Then /^the Course Calculators should fit in the viewport without horizontal scrolling$/
     */
    public function the_course_calculators_should_reflow(): void {
        $failures = $this->getSession()->evaluateScript(<<<'JS'
return (() => {
    const drawer = document.querySelector('#theme_boost-drawers-blocks .drawercontent');
    const calculators = [...drawer.querySelectorAll('.advanced-calculator')];
    const failures = [];
    const escapes = (outer, inner) => inner.left < outer.left - 1 || inner.right > outer.right + 1;
    for (const element of [document.documentElement, drawer]) {
        if (element.scrollWidth > element.clientWidth + 1) {
            const overflow = element.scrollWidth - element.clientWidth;
            failures.push(`${element.tagName} ${element.className} scrolls horizontally by ${overflow}px`);
        }
    }

    if (!calculators.length) {
        failures.push('The calculator blocks were not rendered in the drawer.');
    }
    const selector = 'label, button, .advanced-calculator__mode, .advanced-calculator__hint, ' +
        '[data-region="operation"], [data-region="error"], .advanced-calculator__history-title, .advanced-calculator__history-item';
    for (const calculator of calculators) {
        const shell = calculator.querySelector('.advanced-calculator__shell');
        const bounds = shell.getBoundingClientRect();
        if (shell.scrollWidth > shell.clientWidth + 1 || escapes(drawer.getBoundingClientRect(), bounds)) {
            failures.push(`${calculator.dataset.mode} calculator overflows its shell or drawer`);
        }
        for (const element of calculator.querySelectorAll(selector)) {
            const box = element.getBoundingClientRect();
            const range = document.createRange();
            range.selectNodeContents(element);
            if (escapes(bounds, box) || [...range.getClientRects()].some(rect =>
                rect.width > 0 && rect.height > 0 && (escapes(bounds, rect) || escapes(box, rect)))) {
                failures.push(`${calculator.dataset.mode} text overflows: ${element.textContent.trim()}`);
            }
        }
        // A single-line input can scroll its text internally while the input itself fits the shell.
        if (escapes(bounds, calculator.querySelector('input').getBoundingClientRect())) {
            failures.push(`${calculator.dataset.mode} input overflows the shell`);
        }
    }
    return failures;
})()
JS);
        if ($failures) {
            throw new \Exception(implode(PHP_EOL, $failures));
        }
    }

    /**
     * Check that separate block instances keep separate display values.
     *
     * @Then /^the Course Calculator displays should be in order:$/
     * @param \Behat\Gherkin\Node\TableNode $table
     * @return void
     */
    public function the_course_calculator_displays_should_be_in_order(\Behat\Gherkin\Node\TableNode $table): void {
        $displays = $this->find_all('css', '.block_course_calculator [data-region="display"]');
        $expected = $table->getRows();
        if (count($displays) !== count($expected)) {
            throw new \Exception('The number of calculator displays does not match the expected values.');
        }
        foreach ($displays as $index => $display) {
            $actual = $this->normalise_calculator_text((string)$display->getValue());
            if ($actual !== $this->normalise_calculator_text($expected[$index][0])) {
                throw new \Exception('Calculator display ' . ($index + 1) . ' has unexpected value "' . $actual . '".');
            }
        }
    }

    /**
     * Check both the pressed state and its visible checkmark in each scientific calculator.
     *
     * @Then /^the Course Calculator selected angle modes should be in order:$/
     * @param \Behat\Gherkin\Node\TableNode $table Expected mode for each calculator
     * @return void
     */
    public function the_course_calculator_selected_angle_modes_should_be_in_order(\Behat\Gherkin\Node\TableNode $table): void {
        $script = <<<'JS'
(function() {
    const calculators = document.querySelectorAll('.block_course_calculator .advanced-calculator[data-mode="scientific"]');
    return JSON.stringify(Array.from(calculators, calculator => {
        const angles = Array.from(calculator.querySelectorAll('button[data-action="angle-mode"]'));
        const selected = angles.filter(button => button.getAttribute('aria-pressed') === 'true');
        if (angles.length !== 2 || selected.length !== 1) {
            return null;
        }
        const indicatorsMatch = angles.every(button => {
            const active = button === selected[0];
            const check = button.querySelector('.advanced-calculator__angle-check');
            if (!check || button.getAttribute('aria-pressed') !== String(active)) {
                return false;
            }
            const style = getComputedStyle(check);
            return style.visibility === (active ? 'visible' : 'hidden') &&
                parseFloat(style.borderBottomWidth) > 0 && parseFloat(style.borderRightWidth) > 0;
        });
        return indicatorsMatch ? selected[0].dataset.value : null;
    }));
})()
JS;
        $actual = json_decode($this->getSession()->evaluateScript($script), true);
        if ($actual !== array_column($table->getRows(), 0)) {
            throw new \Exception('The calculator angle selection or checkmark did not match the expected mode.');
        }
    }

    /**
     * Check numeric display value with a tolerance.
     *
     * @Then /^the Course Calculator display should be approximately "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_display_should_be_approximately(string $expected): void {
        $display = $this->find('css', '.block_course_calculator [data-region="display"]');
        if (!$display) {
            throw new \Exception('Calculator display was not found.');
        }

        $actual = $this->normalise_calculator_text((string)$display->getValue());
        $expectednumber = (float)$expected;
        $actualnumber = (float)$actual;
        $tolerance = 0.000000001;

        if (abs($actualnumber - $expectednumber) > $tolerance) {
            throw new \Exception(
                'Expected calculator display approximately "' . $expected .
                '" but found "' . $actual . '".'
            );
        }
    }

    /**
     * Check operation line.
     *
     * @Then /^the Course Calculator operation should be "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_operation_should_be(string $expected): void {
        $operation = $this->find('css', '.block_course_calculator [data-region="operation"]');
        if (!$operation) {
            throw new \Exception('Calculator operation area was not found.');
        }

        $actual = trim((string)$operation->getText());
        if ($this->normalise_calculator_text($actual) !== $this->normalise_calculator_text($expected)) {
            throw new \Exception('Expected calculator operation "' . $expected . '" but found "' . $actual . '".');
        }
    }

    /**
     * Normalise calculator text for locale-independent Behat comparisons.
     *
     * @param string $value
     * @return string
     */
    protected function normalise_calculator_text(string $value): string {
        return str_replace([',', ' '], '', $value);
    }

    /**
     * Check mode badge text.
     *
     * @Then /^the Course Calculator mode badge should be "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_mode_badge_should_be(string $expected): void {
        $badge = $this->find('css', '.block_course_calculator .advanced-calculator__mode');
        if (!$badge) {
            throw new \Exception('Calculator mode badge was not found.');
        }

        $actual = trim((string)$badge->getText());
        if ($actual !== $expected) {
            throw new \Exception('Expected calculator mode badge "' . $expected . '" but found "' . $actual . '".');
        }
    }

    /**
     * Check that calculator initialisation did not move focus to its input.
     *
     * @Then /^the Course Calculator input should not be focused$/
     * @return void
     */
    public function the_course_calculator_input_should_not_be_focused(): void {
        $isfocused = $this->getSession()->evaluateScript(
            'return document.activeElement === ' .
            'document.querySelector(\'.block_course_calculator [data-region="display"]\');'
        );

        if ($isfocused) {
            throw new \Exception('The Course Calculator input unexpectedly received focus.');
        }
    }

    /**
     * Check that history contains a text fragment.
     *
     * @Then /^the Course Calculator history should contain "([^"]*)"$/
     * @param string $expected
     * @return void
     */
    public function the_course_calculator_history_should_contain(string $expected): void {
        $history = $this->find('css', '.block_course_calculator [data-region="history"]');
        if (!$history) {
            throw new \Exception('Calculator history was not found.');
        }

        $actual = (string)$history->getText();
        if (mb_strpos($actual, $expected) === false) {
            throw new \Exception('Expected calculator history to contain "' . $expected . '" but found "' . $actual . '".');
        }
    }
}
