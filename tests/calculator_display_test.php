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

namespace block_course_calculator;

/**
 * Tests for localized calculator display markup.
 *
 * @package    block_course_calculator
 * @category   test
 * @copyright  2026 Toni Jokinen, University of Helsinki
 * @license    http://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */
#[\PHPUnit\Framework\Attributes\CoversNothing]
final class calculator_display_test extends \basic_testcase {
    /**
     * Test English rendering for both modes.
     */
    public function test_english_display(): void {
        $this->assert_display_associations('en', 'Calculation', 'History', [
            'basic' => 'Type numbers and operators, then press Enter. Use a dot or comma for decimals. ' .
                'With the display focused, press C to clear, S to store or R to recall.',
            'scientific' => 'Type an expression and press Enter. Use a dot or comma for decimals ' .
                'and E for powers of ten (1E-7). ' .
                'Press Esc to clear. Use Tab to reach MS (store) or MR (recall), then press Enter or Space.',
        ], ['DEG' => 'DEG, Degrees', 'RAD' => 'RAD, Radians']);
    }

    /**
     * Test Finnish rendering for both modes.
     */
    public function test_finnish_display(): void {
        $this->assert_display_associations('fi', 'Laskutoimitus', 'Laskuhistoria', [
            'basic' => 'Kirjoita luvut ja laskumerkit ja paina Enter. Desimaalierottimeksi käy piste tai pilkku. ' .
                'Kun kohdistus on näytössä, tyhjennä lasku C:llä, tallenna muistiin S:llä tai palauta muistista R:llä.',
            'scientific' => 'Kirjoita laskutoimitus ja paina Enter. Desimaalierottimeksi käy piste tai pilkku. ' .
                'Merkitse kymmenen potenssi E:llä (1E-7). ' .
                'Esc tyhjentää laskun. Siirry sarkaimella MS- tai MR-painikkeeseen. Paina Enter tai välilyönti.',
        ], ['DEG' => 'DEG, Asteet', 'RAD' => 'RAD, Radiaanit']);
    }

    /**
     * Verify that both instances render their own labels, instructions, alerts and history lists.
     *
     * @param string $language Language of the supplied strings
     * @param string $label Expected visible label
     * @param string $historytitle Expected history heading
     * @param array $hints Expected instructions by calculator mode
     * @param array $anglenames Expected accessible names of the angle buttons
     */
    private function assert_display_associations(
        string $language,
        string $label,
        string $historytitle,
        array $hints,
        array $anglenames,
    ): void {
        $pluginpath = dirname(__DIR__);
        $string = [];
        require("{$pluginpath}/lang/{$language}/block_course_calculator.php");
        // Use the bundled translations so the test does not require the Finnish core language pack.
        $engine = new \Mustache_Engine(['helpers' => [
            'str' => static fn(string $text): string => $string[trim(explode(',', $text, 2)[0])],
        ]]);
        $template = file_get_contents("{$pluginpath}/templates/calculator.mustache");
        $html = '<!doctype html><html><head><meta charset="utf-8"></head><body>';
        foreach (array_keys($hints) as $mode) {
            $html .= $engine->render($template, [
                'elementid' => "calculator-{$mode}",
                'isbasic' => $mode === 'basic',
                'isscientific' => $mode === 'scientific',
                'modebadge' => $mode,
                'decimalseparator' => '.',
            ]);
        }

        $document = new \DOMDocument();
        $this->assertTrue($document->loadHTML($html . '</body></html>'));
        $xpath = new \DOMXPath($document);
        foreach ($hints as $mode => $instructions) {
            $id = "calculator-{$mode}";
            $input = $document->getElementById("{$id}-display");
            $hint = $document->getElementById("{$id}-hint");
            $error = $document->getElementById("{$id}-error");
            $labels = $xpath->query("//*[@id='{$id}']//label[@for='{$id}-display']");

            $this->assertCount(1, $labels);
            $this->assertSame($label, trim($labels->item(0)->textContent));
            $this->assertInstanceOf(\DOMElement::class, $input);
            $this->assertInstanceOf(\DOMElement::class, $hint);
            $this->assertInstanceOf(\DOMElement::class, $error);
            $this->assertFalse($input->hasAttribute('aria-label'));
            $this->assertFalse($input->hasAttribute('aria-labelledby'));
            $descriptions = ["{$id}-error"];
            $pending = $xpath->query("//*[@id='{$id}']//*[@data-region='pending-operation']");
            if ($mode === 'basic') {
                $pendingid = "{$id}-pending-operation";
                $this->assertCount(1, $pending);
                $this->assertSame($document->getElementById($pendingid), $pending->item(0));
                $this->assertTrue($pending->item(0)->hasAttribute('hidden'));
                $this->assertSame('', $pending->item(0)->textContent);
                $this->assertFalse($pending->item(0)->hasAttribute('tabindex'));
                $this->assertFalse($pending->item(0)->hasAttribute('aria-live'));
                $this->assertFalse($pending->item(0)->hasAttribute('role'));
                $descriptions[] = $pendingid;
            } else {
                $this->assertCount(0, $pending);
            }
            $descriptions[] = "{$id}-hint";
            $this->assertSame(implode(' ', $descriptions), $input->getAttribute('aria-describedby'));
            $operation = $xpath->query("//*[@id='{$id}']//*[@data-region='operation']")->item(0);
            $this->assertInstanceOf(\DOMElement::class, $operation);
            $this->assertSame('true', $operation->getAttribute('aria-hidden'));
            $this->assertSame($instructions, trim($hint->textContent));
            $this->assertSame('false', $input->getAttribute('aria-invalid'));
            $this->assertSame('alert', $error->getAttribute('role'));
            $this->assertSame('assertive', $error->getAttribute('aria-live'));
            $this->assertSame('true', $error->getAttribute('aria-atomic'));
            $this->assertSame("{$id}-error", $input->nextElementSibling->getAttribute('id'));
            $status = $xpath->query("//*[@id='{$id}']//*[@data-region='announcement']")->item(0);
            $this->assertInstanceOf(\DOMElement::class, $status);
            $this->assertSame('status', $status->getAttribute('role'));
            $this->assertSame('polite', $status->getAttribute('aria-live'));

            $headingid = "{$id}-history-title";
            $this->assertCount(1, $xpath->query("//*[@id='{$headingid}']"));
            $heading = $xpath->query("//*[@id='{$id}']//h4[@id='{$headingid}']")->item(0);
            $this->assertInstanceOf(\DOMElement::class, $heading);
            $this->assertSame($historytitle, trim($heading->textContent));
            $history = $xpath->query("//*[@id='{$id}']//ol[@data-region='history']")->item(0);
            $this->assertInstanceOf(\DOMElement::class, $history);
            $this->assertSame($headingid, $history->getAttribute('aria-labelledby'));
            $this->assertSame('list', $history->getAttribute('role'));
            $this->assertSame(0, $history->getElementsByTagName('li')->length);
            $this->assertFalse($history->hasAttribute('tabindex'));
            $this->assertFalse($history->hasAttribute('aria-live'));

            $memory = $xpath->query("//*[@id='{$id}']//button[starts-with(@data-action, 'memory-')]");
            $this->assertCount(5, $memory);
            $actions = ['memory-clear', 'memory-recall', 'memory-add', 'memory-subtract', 'memory-store'];
            foreach ($memory as $index => $button) {
                $this->assertSame($actions[$index], $button->getAttribute('data-action'));
            }
            $shortcuts = $xpath->query("//*[@id='{$id}']//button[@aria-keyshortcuts]");
            $this->assertCount($mode === 'basic' ? 3 : 0, $shortcuts);
            $store = $memory->item(4);
            $this->assertSame('MS', trim($store->textContent));
            $this->assertSame('MS, ' . $string['memorystore'], $store->getAttribute('aria-label'));
            if ($mode === 'basic') {
                foreach (['clear' => 'C', 'memory-store' => 'S', 'memory-recall' => 'R'] as $action => $key) {
                    $button = $xpath->query("//*[@id='{$id}']//button[@data-action='{$action}']")->item(0);
                    $this->assertSame($key, $button->getAttribute('aria-keyshortcuts'));
                }
            }

            $angles = $xpath->query("//*[@id='{$id}']//button[@data-action='angle-mode']");
            $this->assertCount($mode === 'scientific' ? 2 : 0, $angles);
            foreach ($angles as $angle) {
                $value = $angle->getAttribute('data-value');
                $this->assertSame($anglenames[$value], $angle->getAttribute('aria-label'));
                $this->assertSame($value, trim($angle->textContent));
                $this->assertSame($value === 'DEG' ? 'true' : 'false', $angle->getAttribute('aria-pressed'));
                $check = $xpath->query('./span[@class="advanced-calculator__angle-check"]', $angle)->item(0);
                $this->assertInstanceOf(\DOMElement::class, $check);
                $this->assertSame('true', $check->getAttribute('aria-hidden'));
                $this->assertFalse($check->hasAttribute('tabindex'));
            }
        }
    }
}
