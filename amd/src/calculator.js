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
 * Calculator interaction and expression evaluation.
 *
 * @module     block_course_calculator/calculator
 * @copyright  2024 Toni Jokinen, University of Helsinki
 * @license    http://www.gnu.org/copyleft/gpl.html GNU GPL v3 or later
 */

import {getStrings} from 'core/str';

const MAX_HISTORY_ITEMS = 5;
const PRECEDENCE = {"+": 1, "-": 1, "*": 2, "/": 2, "%": 2, "^": 3, "NEG": 3, "!": 5};
const RIGHT_ASSOCIATIVE = {"^": true, "NEG": true};
const SUPPORTED_FUNCTIONS = {
    sin: {min: 1, max: 1},
    cos: {min: 1, max: 1},
    tan: {min: 1, max: 1},
    asin: {min: 1, max: 1},
    acos: {min: 1, max: 1},
    atan: {min: 1, max: 1},
    sqrt: {min: 1, max: 1},
    abs: {min: 1, max: 1},
    ln: {min: 1, max: 1},
    log: {min: 1, max: 1},
    exp: {min: 1, max: 1},
    pow: {min: 2, max: 2},
    min: {min: 1, max: Infinity},
    max: {min: 1, max: Infinity},
    round: {min: 1, max: 1},
    floor: {min: 1, max: 1},
    ceil: {min: 1, max: 1},
};
const messages = {};
const errorAnnouncementTimers = new WeakMap();

const loadStrings = async() => {
    const names = [
        "errorinvalidexpression",
        "errordivisionbyzero",
        "errorunknownfunction",
        "errorinvalidnumber",
        "errorarity",
        "errorfactorial",
        "errordomain",
        "erroroverflow",
        "errorexponentdigits",
        "errorunclosedparenthesis",
        "errorunmatchedclosingparenthesis",
        "historycleared",
        "memoryannouncement",
        "memorycleared",
        "memoryempty",
        "memoryrecalled",
        "percentageannouncement",
        "resultannouncement",
    ];
    const values = await getStrings(names.map((key) => ({key: key, component: "block_course_calculator"})));
    names.forEach((key, index) => {
        messages[key] = values[index];
    });
};

const isDigit = (char) => char >= "0" && char <= "9";
const isAlpha = (char) => /[a-z_]/i.test(char);
const isEntryCharacter = (value) => /^[0-9.,]$/.test(value) || ["pi", "e", "("].includes(value);
const isOperatorCharacter = (value) => ["+", "-", "*", "/", "^"].includes(value);
const createLocale = (decimalseparator) => ({
    decimalSeparator: decimalseparator === "." ? "." : ",",
    groupSeparator: " ",
});
const NUMBER_PATTERN = /^(?:\d+(?:[.,]\d*)?|[.,]\d+)(?:e[+-]?\d+)?/i;
const SCIENTIFIC_TOKEN_PATTERN = new RegExp("[a-z_][a-z0-9_]*|" + NUMBER_PATTERN.source.slice(1), "gi");
const countIntegerGroupingGaps = (literal, start, gaps) => {
    const integerLength = literal.match(/^\d*/)[0].length;
    const integerEnd = start + integerLength;
    const decimal = literal[integerLength];
    if ((decimal === "." || decimal === ",") &&
            ((integerLength > 0 && gaps.has(integerEnd)) ||
                (isDigit(literal[integerLength + 1]) && gaps.has(integerEnd + 1)))) {
        return null;
    }

    let groupStart = start;
    let count = 0;
    for (let offset = start + 1; offset < integerEnd; offset += 1) {
        const separator = gaps.get(offset);
        if (!separator) {
            continue;
        }
        const groupLength = offset - groupStart;
        if (separator.length !== 1 || !/[ \u00a0\u202f]/.test(separator) ||
                groupLength > 3 || (groupStart !== start && groupLength !== 3)) {
            return null;
        }
        count += 1;
        groupStart = offset;
    }
    return groupStart === start || integerEnd - groupStart === 3 ? count : null;
};
const normalizeScientificExpression = (expression) => {
    const compact = expression.replace(/\s+/g, "");
    if (compact === expression) {
        return compact;
    }

    // Record whitespace boundaries before validating the numeric spans in the compact spelling.
    const gaps = new Map();
    let removed = 0;
    let digitGaps = 0;
    for (const gap of expression.matchAll(/\s+/g)) {
        const offset = gap.index - removed;
        gaps.set(offset, gap[0]);
        removed += gap[0].length;
        if (isDigit(compact[offset - 1]) && isDigit(compact[offset])) {
            digitGaps += 1;
        }
    }

    for (const token of compact.matchAll(SCIENTIFIC_TOKEN_PATTERN)) {
        if (isAlpha(token[0][0])) {
            continue;
        }
        const count = countIntegerGroupingGaps(token[0], token.index, gaps);
        if (count === null) {
            return null;
        }
        digitGaps -= count;
    }
    // Any remaining digit gap is outside an integer part, for example in a fraction or exponent.
    return digitGaps === 0 ? compact : null;
};
const scientificExpressionForCalculation = (expression) => {
    const normalized = normalizeScientificExpression(expression);
    if (normalized === null) {
        throw new Error("errorinvalidnumber");
    }
    return normalized;
};
const numberToString = (value) => {
    ensureFinite(value);
    if (Number.isInteger(value)) {
        return String(value);
    }
    // Fixed decimal rounding would turn small nonzero answers into zero.
    const rounded = Math.abs(value) < 0.000001 ? value.toPrecision(11) : value.toFixed(10);
    return String(Number(rounded));
};
const canonicalNumberString = (text) => {
    const value = String(text || "").trim().replace(/\s+/g, "");
    if (!value) {
        return "0";
    }
    if (/^[+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+)e[+-]?\d+$/i.test(value)) {
        return value.replace(",", ".").toLowerCase();
    }

    let sign = "";
    let body = value;
    if (body.startsWith("-")) {
        sign = "-";
        body = body.substring(1);
    }

    const lastdot = body.lastIndexOf(".");
    const lastcomma = body.lastIndexOf(",");
    let decimalindex = -1;

    if (lastdot !== -1 && lastcomma !== -1) {
        decimalindex = Math.max(lastdot, lastcomma);
    } else if (lastdot !== -1) {
        decimalindex = lastdot;
    } else if (lastcomma !== -1) {
        decimalindex = lastcomma;
    }

    let integerpart = body;
    let fractionpart = "";
    if (decimalindex !== -1) {
        integerpart = body.substring(0, decimalindex);
        fractionpart = body.substring(decimalindex + 1);
    }

    integerpart = integerpart.replace(/[.,]/g, "").replace(/\D/g, "");
    fractionpart = fractionpart.replace(/[.,]/g, "").replace(/\D/g, "");

    if (integerpart === "") {
        integerpart = "0";
    }

    return sign + integerpart + (decimalindex !== -1 ? "." + fractionpart : "");
};
const addGrouping = (integerpart, separator) => integerpart.replace(/\B(?=(\d{3})+(?!\d))/g, separator);
const localizeCanonicalNumber = (text, locale, usegrouping) => {
    let value = String(text || "0");
    const exponentMatch = value.match(/[eE][+-]?\d+$/);
    const exponent = exponentMatch ? exponentMatch[0].toUpperCase() : "";
    if (exponent) {
        value = value.substring(0, value.length - exponent.length);
    }
    let sign = "";
    if (value.startsWith("-")) {
        sign = "-";
        value = value.substring(1);
    }

    const hassuffixdecimal = value.endsWith(".");
    const parts = value.split(".");
    let integerpart = parts[0] || "0";
    const fractionpart = parts.length > 1 ? parts.slice(1).join("") : "";

    if (usegrouping) {
        integerpart = addGrouping(integerpart, locale.groupSeparator);
    }

    let output = sign + integerpart;
    if (fractionpart !== "") {
        output += locale.decimalSeparator + fractionpart;
    } else if (hassuffixdecimal) {
        output += locale.decimalSeparator;
    }

    return output + exponent;
};
const appendNumberDisplayOffsets = (displayOffsets, formatted, rawOffset, startsWithDigit, groupSeparator) => {
    for (let offset = 0; offset < formatted.length; offset += 1) {
        // Group separators and the zero added before a leading decimal have no source character.
        if (formatted[offset] !== groupSeparator && (offset !== 0 || startsWithDigit)) {
            rawOffset += 1;
        }
        displayOffsets.push(rawOffset);
    }
};
const formatExpressionForDisplay = (expression, locale, displayOffsets) => {
    const source = String(expression || "");
    let output = "";
    let index = 0;

    while (index < source.length) {
        const char = source[index];
        const next = source[index + 1] || "";

        if (isDigit(char) || ((char === "." || char === ",") && isDigit(next))) {
            const token = source.substring(index).match(NUMBER_PATTERN)[0];
            const formatted = localizeCanonicalNumber(canonicalNumberString(token), locale, true);
            if (displayOffsets) {
                appendNumberDisplayOffsets(displayOffsets, formatted, index, isDigit(char), locale.groupSeparator);
            }
            output += formatted;
            index += token.length;
            continue;
        }

        output += char;
        index += 1;
        displayOffsets?.push(index);
    }

    return output;
};

const tokenize = (source, recoverTrailingExponent = false) => {
    const tokens = [];
    let index = 0;
    while (index < source.length) {
        const char = source[index];
        if (isDigit(char) || ((char === "." || char === ",") && isDigit(source[index + 1] || ""))) {
            let number = source.substring(index).match(NUMBER_PATTERN)[0];
            // A bare exponent suffix after a number requires digits, even when followed by a delimiter.
            const suffix = source.slice(index + number.length);
            const incompleteExponent = suffix.match(/^e[+-]?(?=$|[),;])/i);
            if (incompleteExponent) {
                if (!recoverTrailingExponent || incompleteExponent[0] !== suffix) {
                    throw new Error("errorexponentdigits");
                }
                // Clear Entry can remove the whole draft literal before its exponent is finished.
                number += suffix;
            }
            tokens.push({type: "number", value: number.replace(",", "."), sourceIndex: index});
            index += number.length;
            continue;
        }
        if (isAlpha(char)) {
            let end = index + 1;
            while (end < source.length && /[a-z0-9_]/i.test(source[end])) {
                end += 1;
            }
            tokens.push({type: "identifier", value: source.slice(index, end), sourceIndex: index});
            index = end;
            continue;
        }
        if ("+-*/%^(),;!".includes(char)) {
            tokens.push({type: "operator", value: char === ";" ? "," : char, sourceIndex: index});
            index += 1;
            continue;
        }
        throw new Error("errorinvalidexpression");
    }
    return tokens;
};

const endsOperand = (token) => token && (token.type !== "operator" || token.value === ")" || token.value === "!");

const popUntilOpeningParenthesis = (operators, output) => {
    while (operators.length && operators[operators.length - 1].value !== "(") {
        output.push(operators.pop());
    }
};

const processIdentifierToken = (token, nextToken, operators, output) => {
    if (nextToken && nextToken.type === "operator" && nextToken.value === "(") {
        operators.push({type: "function", value: token.value});
    } else {
        output.push(token);
    }
};

const processFunctionSeparator = (hasOperand, operators, output) => {
    popUntilOpeningParenthesis(operators, output);
    const opening = operators[operators.length - 1];
    if (!hasOperand || opening?.separators === undefined) {
        throw new Error("errorinvalidexpression");
    }
    opening.separators += 1;
};

const processOpeningParenthesis = (token, hasOperand, operators) => {
    const isFunctionCall = operators[operators.length - 1]?.type === "function";
    if (hasOperand && !isFunctionCall) {
        throw new Error("errorinvalidexpression");
    }
    // Keep argument separators on the matching call's parenthesis, including within nested calls.
    operators.push(isFunctionCall ? {...token, separators: 0} : token);
};

const processClosingParenthesis = (previousToken, hasOperand, operators, output) => {
    popUntilOpeningParenthesis(operators, output);
    const opening = operators.pop();
    if (!opening) {
        throw new Error("errorunmatchedclosingparenthesis");
    }
    const isFunctionCall = opening.separators !== undefined;
    // Leave empty calls to the existing function arity check. Empty grouping is invalid.
    if (!hasOperand && !(isFunctionCall && previousToken?.value === "(")) {
        throw new Error("errorinvalidexpression");
    }
    if (isFunctionCall) {
        const fn = operators.pop();
        output.push({type: "function", value: fn.value, argc: hasOperand ? opening.separators + 1 : 0});
    }
};

const pushRpnOperator = (token, previousToken, operators, output) => {
    const operator = token.value === "-" && !endsOperand(previousToken) ? "NEG" : token.value;

    while (operators.length) {
        const top = operators[operators.length - 1];
        if (top.type === "function" || top.value === "(") {
            break;
        }
        const topPrecedence = PRECEDENCE[top.value];
        const currentPrecedence = PRECEDENCE[operator];
        const shouldPop = RIGHT_ASSOCIATIVE[operator]
            ? currentPrecedence < topPrecedence
            : currentPrecedence <= topPrecedence;
        if (!shouldPop) {
            break;
        }
        output.push(operators.pop());
    }
    operators.push({type: "operator", value: operator});
};

const processRpnToken = (token, previousToken, nextToken, operators, output) => {
    const hasOperand = endsOperand(previousToken);
    if (token.type !== "operator") {
        if (hasOperand) {
            throw new Error("errorinvalidexpression");
        }
        if (token.type === "number") {
            output.push(token);
        } else {
            processIdentifierToken(token, nextToken, operators, output);
        }
    } else if (token.value === ",") {
        processFunctionSeparator(hasOperand, operators, output);
    } else if (token.value === "(") {
        processOpeningParenthesis(token, hasOperand, operators);
    } else if (token.value === ")") {
        processClosingParenthesis(previousToken, hasOperand, operators, output);
    } else {
        // Minus can start an operand. Binary operators and postfix factorial need a completed operand.
        if (!hasOperand && token.value !== "-") {
            throw new Error("errorinvalidexpression");
        }
        pushRpnOperator(token, previousToken, operators, output);
    }
};

const toRpn = (tokens) => {
    const output = [];
    const operators = [];
    tokens.forEach((token, position) => {
        processRpnToken(token, tokens[position - 1], tokens[position + 1], operators, output);
    });

    while (operators.length) {
        const token = operators.pop();
        if (token.value === "(" || token.value === ")") {
            throw new Error(token.value === "(" ? "errorunclosedparenthesis" : "errorunmatchedclosingparenthesis");
        }
        output.push(token);
    }
    if (!endsOperand(tokens[tokens.length - 1])) {
        throw new Error("errorinvalidexpression");
    }
    return output;
};

const needsTrailingOperand = (expression, allowMalformedOperand = false) => {
    let tokens;
    try {
        tokens = tokenize(scientificExpressionForCalculation(expression));
    } catch (exception) {
        // A malformed operand can still be wrapped for editing. Evaluation will validate the original text.
        if (allowMalformedOperand && ["errorinvalidnumber", "errorinvalidexpression"].includes(exception.message)) {
            return false;
        }
        throw exception;
    }
    if (endsOperand(tokens.at(-1))) {
        return false;
    }

    // Validate the draft with a stand-in operand so exponent signs cannot be mistaken for operators.
    try {
        toRpn([...tokens, {type: "number", value: "0"}]);
    } catch (exception) {
        // The user can still close surrounding parentheses after filling the operand.
        if (exception.message !== "errorunclosedparenthesis") {
            throw exception;
        }
    }
    return true;
};

const resolveIdentifier = (identifier) => {
    const lowered = identifier.toLowerCase();
    if (lowered === "pi") {
        return Math.PI;
    }
    if (identifier === "e") {
        return Math.E;
    }
    throw new Error("errorinvalidexpression");
};

const fromRadians = (value, angleMode) => angleMode === "DEG" ? (value * 180 / Math.PI) : value;
const ensureFinite = (value) => {
    if (!Number.isFinite(value)) {
        throw new Error("erroroverflow");
    }
    return value;
};

const productRoundoff = (left, right, product) => {
    // Split already scaled operands into high and low binary64 parts to recover a rounded product's error.
    const splitter = 2 ** 27 + 1;
    const leftSplit = splitter * left;
    const rightSplit = splitter * right;
    const leftHigh = leftSplit - (leftSplit - left);
    const rightHigh = rightSplit - (rightSplit - right);
    const leftLow = left - leftHigh;
    const rightLow = right - rightHigh;
    return (((leftHigh * rightHigh - product) + leftHigh * rightLow) + leftLow * rightHigh) + leftLow * rightLow;
};

const percentOf = (base, rate) => {
    if (Math.abs(rate) === 100) {
        return rate > 0 ? base : -base;
    }
    const product = base * rate;
    const minNormal = 2 ** -1022;
    if (Number.isFinite(product) && (product === 0 || Math.abs(product) >= 100 * minNormal)) {
        return product / 100;
    }

    const sign = (base < 0) === (rate < 0) ? 1 : -1;
    if (!Number.isFinite(product)) {
        // Scale the product down by 2^1024 using exact binary factors before dividing by 100.
        const left = Math.abs(base) * 2 ** -512;
        const right = Math.abs(rate) * 2 ** -512;
        const scaled = left * right;
        // An exact scaled product just below 100 can round to 100. Check which side of the overflow midpoint it is on.
        if (scaled === 100 && productRoundoff(left, right, scaled) < -100 * 2 ** -54) {
            return sign * Number.MAX_VALUE;
        }
        return ensureFinite(sign * (scaled / 100) * 2 ** 1023 * 2);
    }

    // Keep the multiplication normal when the percentage would be subnormal.
    const left = Math.abs(base) * 2 ** 512;
    const right = Math.abs(rate) * 2 ** 512;
    const scaled = left * right;
    const rounded = (scaled / 400) * minNormal;
    const halfMinScaled = 100 * 2 ** -51;
    if (rounded === 0 && (scaled > halfMinScaled ||
            (scaled === halfMinScaled && productRoundoff(left, right, scaled) > 0))) {
        return sign * Number.MIN_VALUE;
    }
    return sign * rounded;
};

const factorial = (value) => {
    if (!Number.isInteger(value) || value < 0) {
        throw new Error("errorfactorial");
    }
    let total = 1;
    for (let i = 2; i <= value; i += 1) {
        total *= i;
        ensureFinite(total);
    }
    return total;
};

const forwardTrig = (name, value, angleMode, piScale) => {
    if (angleMode === "RAD") {
        // Only a proven half-integer multiple of symbolic pi is a pole. A numeric radian input is a dyadic value.
        if (name === "tan" && piScale && Math.abs(piScale.numerator % piScale.denominator) * 2 ===
                Math.abs(piScale.denominator)) {
            throw new Error("errordomain");
        }
        return ensureFinite(Math[name](value));
    }

    // Reduce the represented degree value before converting a small offset from the nearest quadrant.
    const degrees = value % 360;
    const quarterTurns = Math.round(degrees / 90);
    const quadrant = (quarterTurns + 4) % 4;
    const offset = quarterTurns === 0 ? degrees : degrees - quarterTurns * 90;
    const radians = offset * (Math.PI / 180);
    const oddQuadrant = quadrant % 2 !== 0;
    if (name === "tan") {
        if (oddQuadrant && offset === 0) {
            throw new Error("errordomain");
        }
        const tangent = Math.tan(radians);
        return ensureFinite(oddQuadrant ? -1 / tangent : tangent);
    }
    const isSine = name === "sin";
    const result = isSine !== oddQuadrant ? Math.sin(radians) : Math.cos(radians);
    const negative = isSine ? quadrant >= 2 : quadrant === 1 || quadrant === 2;
    return negative ? -result : result;
};

const realPower = (base, exponent) => {
    if (base === 0 && exponent < 0) {
        throw new Error("errordivisionbyzero");
    }
    if (base < 0 && !Number.isInteger(exponent)) {
        throw new Error("errordomain");
    }
    return Math.pow(base, exponent);
};

const FUNCTION_HANDLERS = {
    sin: (args, angleMode) => forwardTrig("sin", args[0], angleMode),
    cos: (args, angleMode) => forwardTrig("cos", args[0], angleMode),
    tan: (args, angleMode, piScale) => forwardTrig("tan", args[0], angleMode, piScale),
    asin: (args, angleMode) => {
        if (args[0] < -1 || args[0] > 1) {
            throw new Error("errordomain");
        }
        return ensureFinite(fromRadians(Math.asin(args[0]), angleMode));
    },
    acos: (args, angleMode) => {
        if (args[0] < -1 || args[0] > 1) {
            throw new Error("errordomain");
        }
        return ensureFinite(fromRadians(Math.acos(args[0]), angleMode));
    },
    atan: (args, angleMode) => ensureFinite(fromRadians(Math.atan(args[0]), angleMode)),
    sqrt: (args) => {
        if (args[0] < 0) {
            throw new Error("errordomain");
        }
        return ensureFinite(Math.sqrt(args[0]));
    },
    abs: (args) => ensureFinite(Math.abs(args[0])),
    ln: (args) => {
        if (args[0] <= 0) {
            throw new Error("errordomain");
        }
        return ensureFinite(Math.log(args[0]));
    },
    log: (args) => {
        if (args[0] <= 0) {
            throw new Error("errordomain");
        }
        return ensureFinite(Math.log(args[0]) / Math.log(10));
    },
    exp: (args) => ensureFinite(Math.exp(args[0])),
    pow: (args) => ensureFinite(realPower(args[0], args[1])),
    min: (args) => ensureFinite(Math.min.apply(null, args)),
    max: (args) => ensureFinite(Math.max.apply(null, args)),
    round: (args) => ensureFinite(Math.round(args[0])),
    floor: (args) => ensureFinite(Math.floor(args[0])),
    ceil: (args) => ensureFinite(Math.ceil(args[0])),
};

const callFunction = (name, args, angleMode) => {
    const fnName = name.toLowerCase();
    const meta = SUPPORTED_FUNCTIONS[fnName];
    const handler = FUNCTION_HANDLERS[fnName];
    if (!meta || !handler) {
        throw new Error("errorunknownfunction");
    }
    if (args.length < meta.min || args.length > meta.max) {
        throw new Error("errorarity");
    }
    return handler(args.map(arg => arg.value), angleMode, args[0]?.piScale);
};

const safeFraction = (numerator, denominator) =>
    Number.isSafeInteger(numerator) && Number.isSafeInteger(denominator) && denominator !== 0
        ? {numerator, denominator} : null;

const representedFraction = (value) => {
    let denominator = 1;
    let numerator = value;
    while (!Number.isInteger(numerator) && denominator < 2 ** 52) {
        numerator *= 2;
        denominator *= 2;
    }
    return safeFraction(numerator, denominator);
};

const addPiScales = (left, right, sign) => {
    const a = left.piScale;
    const b = right.piScale;
    if (!a || !b) {
        if (a && right.value === 0) {
            return a;
        }
        return b && left.value === 0 ? {numerator: sign * b.numerator, denominator: b.denominator} : null;
    }
    const first = a.numerator * b.denominator;
    const second = b.numerator * a.denominator;
    return Number.isSafeInteger(first) && Number.isSafeInteger(second)
        ? safeFraction(first + sign * second, a.denominator * b.denominator) : null;
};

const binaryPiScale = (operator, left, right) => {
    const a = left.piScale;
    const b = right.piScale;
    // This metadata is only for pole recognition. Discard it when the operation is not exactly linear in pi.
    if (!a && !b) {
        return null;
    }
    if (operator === "+" || operator === "-") {
        return addPiScales(left, right, operator === "+" ? 1 : -1);
    }
    if (operator === "*" && !(a && b)) {
        const scale = a || b;
        const factor = representedFraction(a ? right.value : left.value);
        return factor && safeFraction(scale.numerator * factor.numerator, scale.denominator * factor.denominator);
    }
    if (operator === "/" && a && !b) {
        const divisor = representedFraction(right.value);
        return divisor && safeFraction(a.numerator * divisor.denominator, a.denominator * divisor.numerator);
    }
    return null;
};

const evaluateBinaryOperator = (operator, left, right) => {
    switch (operator) {
        case "+": return left + right;
        case "-": return left - right;
        case "*": return left * right;
        case "/":
        case "%":
            if (right === 0) {
                throw new Error("errordivisionbyzero");
            }
            return operator === "/" ? left / right : left % right;
        case "^": return realPower(left, right);
        default: throw new Error("errorinvalidexpression");
    }
};

const evaluateExpression = (expression, angleMode) => {
    if (!expression) {
        throw new Error("errorinvalidexpression");
    }
    const rpn = toRpn(tokenize(expression));
    const trackPi = angleMode === "RAD" && rpn.some(token => token.type === "function" && token.value.toLowerCase() === "tan");
    const stack = [];
    rpn.forEach((token) => {
        if (token.type === "number") {
            const value = Number(token.value);
            if (Number.isNaN(value)) {
                throw new Error("errorinvalidnumber");
            }
            stack.push({value: ensureFinite(value)});
            return;
        }
        if (token.type === "identifier") {
            const value = resolveIdentifier(token.value);
            const piScale = trackPi && token.value.toLowerCase() === "pi" ? {numerator: 1, denominator: 1} : null;
            stack.push({value, piScale});
            return;
        }
        if (token.type === "function") {
            if (stack.length < token.argc) {
                throw new Error("errorinvalidexpression");
            }
            stack.push({value: callFunction(token.value, stack.splice(stack.length - token.argc, token.argc), angleMode)});
            return;
        }
        if (token.value === "NEG") {
            if (!stack.length) {
                throw new Error("errorinvalidexpression");
            }
            const {value, piScale} = stack.pop();
            stack.push({value: -value, piScale: piScale && {numerator: -piScale.numerator, denominator: piScale.denominator}});
            return;
        }
        if (token.value === "!") {
            if (!stack.length) {
                throw new Error("errorinvalidexpression");
            }
            stack.push({value: factorial(stack.pop().value)});
            return;
        }
        if (stack.length < 2) {
            throw new Error("errorinvalidexpression");
        }
        const right = stack.pop();
        const left = stack.pop();
        const value = evaluateBinaryOperator(token.value, left.value, right.value);
        stack.push({value: ensureFinite(value), piScale: trackPi ? binaryPiScale(token.value, left, right) : null});
    });
    if (stack.length !== 1) {
        throw new Error("errorinvalidexpression");
    }
    return ensureFinite(stack[0].value);
};

const getTrailingPercentOperand = (expression, angleMode) => {
    const tokens = tokenize(expression);
    const last = tokens.at(-1);
    let operandIndex = tokens.length - 1;
    if (last?.value === ")") {
        let depth = 0;
        for (; operandIndex >= 0; operandIndex -= 1) {
            const token = tokens[operandIndex];
            if (token.value === ")") {
                depth += 1;
            } else if (token.value === "(") {
                depth -= 1;
                if (depth === 0) {
                    break;
                }
            }
        }
    } else if (last?.type !== "number") {
        return null;
    }

    let operatorIndex = operandIndex - 1;
    let sign = 1;
    while (tokens[operatorIndex]?.value === "-" && !endsOperand(tokens[operatorIndex - 1])) {
        sign = -sign;
        operatorIndex -= 1;
    }
    // A function name before the opening parenthesis leaves the call in the whole-expression path.
    const operator = tokens[operatorIndex];
    if (operator?.type !== "operator" || !["+", "-", "*", "/"].includes(operator.value) ||
            !endsOperand(tokens[operatorIndex - 1])) {
        return null;
    }
    const rightValue = last.type === "number"
        ? ensureFinite(Number(last.value))
        : evaluateExpression(expression.slice(tokens[operandIndex].sourceIndex), angleMode);
    return {
        leftExpression: expression.slice(0, operator.sourceIndex),
        operator: operator.value,
        rightValue: sign * rightValue,
    };
};

const formatResult = (value, locale, usegrouping) => {
    return localizeCanonicalNumber(numberToString(value), locale, usegrouping !== false);
};
const updateError = (errorNode, message) => {
    const input = errorNode.previousElementSibling;
    const pendingTimer = errorAnnouncementTimers.get(errorNode);
    if (pendingTimer) {
        window.clearTimeout(pendingTimer);
        errorAnnouncementTimers.delete(errorNode);
    }
    if (!message) {
        errorNode.textContent = "";
        errorNode.classList.remove("is-visible");
        input.setAttribute("aria-invalid", "false");
        return;
    }
    errorNode.classList.add("is-visible");
    input.setAttribute("aria-invalid", "true");
    // Reinsert after the live region has been cleared so repeated errors are announced too.
    errorNode.textContent = "";
    const timer = window.setTimeout(() => {
        errorNode.textContent = message;
        errorAnnouncementTimers.delete(errorNode);
    }, 100);
    errorAnnouncementTimers.set(errorNode, timer);
};
const createStatusAnnouncer = (node) => {
    let timer;
    const clear = () => {
        window.clearTimeout(timer);
        timer = undefined;
        if (node.textContent) {
            node.textContent = "";
        }
    };
    const post = (key, value = "") => {
        clear();
        // Separate removal and insertion so a repeated result is a new live-region update.
        timer = window.setTimeout(() => {
            node.textContent = messages[key].replace("{$a}", value);
            timer = undefined;
        }, 50);
    };
    return {clear, post};
};
const bindCalculatorButtons = (root, input, actionHandlers) => {
    const buttonSelector = "button[data-action]";

    root.addEventListener("mousedown", (event) => {
        if (event.isTrusted && event.button === 0 && document.activeElement === input &&
                event.target.closest(buttonSelector)) {
            // Keep the display selection available when a pointer edits it through the keypad.
            event.preventDefault();
        }
    });

    root.addEventListener("click", (event) => {
        const button = event.target.closest(buttonSelector);
        const handler = button && actionHandlers[button.dataset.action];
        if (!handler) {
            return;
        }

        handler(button.dataset.value || "");
        // Older browsers expose pointer clicks as MouseEvents with a click count.
        const fromPointer = typeof event.pointerType === "string" ? event.pointerType !== "" : event.detail > 0;
        if (event.isTrusted && fromPointer && document.activeElement !== input) {
            input.focus();
        }
    });

    const stopActivationKey = (event) => {
        if ((event.key === "Enter" || event.key === " ") && !event.ctrlKey && !event.altKey && !event.metaKey &&
                (event.target === input || event.target.closest(buttonSelector))) {
            // Keep the button's native activation while containing the key within the calculator.
            event.stopPropagation();
        }
    };
    ["keydown", "keypress", "keyup"].forEach(type => root.addEventListener(type, stopActivationKey));
};
const escapeHtml = (text) => String(text)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#039;");
const renderHistory = (historyNode, historyItems) => {
    historyNode.innerHTML = historyItems.map((item) =>
        '<li class="advanced-calculator__history-item"><div class="advanced-calculator__history-expression">' +
        escapeHtml(item.expression) + '</div><div class="advanced-calculator__history-result">= ' +
        escapeHtml(item.result) + "</div></li>"
    ).join("");
};
const addHistory = (historyNode, historyItems, expression, result) => {
    historyItems.unshift({expression: expression, result: result});
    historyItems.splice(MAX_HISTORY_ITEMS);
    renderHistory(historyNode, historyItems);
};
const clearHistory = (historyNode, historyItems) => {
    historyItems.splice(0, historyItems.length);
    renderHistory(historyNode, historyItems);
};

const bindScientificCalculator = (root, locale) => {
    const input = root.querySelector('[data-region="display"]');
    const operation = root.querySelector('[data-region="operation"]');
    const error = root.querySelector('[data-region="error"]');
    const status = createStatusAnnouncer(root.querySelector('[data-region="announcement"]'));
    const historyNode = root.querySelector('[data-region="history"]');
    const toggles = root.querySelectorAll('[data-action="angle-mode"]');
    let angleMode = "DEG";
    let memoryValue = null;
    let historyItems = [];
    const state = {completedValue: null, expression: "0", placeholderZero: true};
    let lastDisplayValue = input.value;
    let displayOffsets = null;
    let composing = false;
    let errorFromMemory = false;
    let percentageError = "";
    const setError = (message, fromMemory = false) => {
        if (message) {
            status.clear();
        }
        errorFromMemory = fromMemory;
        updateError(error, message);
    };
    const reconcileInput = (nativeEdit = false) => {
        if (composing) {
            return false;
        }
        const changed = input.value !== lastDisplayValue;
        if (nativeEdit || changed) {
            status.clear();
            lastDisplayValue = input.value;
            // A later keystroke can turn a space in the draft into a grouping separator.
            state.expression = lastDisplayValue;
            displayOffsets = null;
            state.completedValue = null;
            state.placeholderZero = false;
            if (changed) {
                percentageError = "";
                setError("");
            }
        }
        return true;
    };
    const displayOffsetAt = (rawOffset) => {
        const offset = displayOffsets?.indexOf(rawOffset) ?? rawOffset;
        return offset === -1 ? input.value.length : offset;
    };
    const renderExpression = (rawcursorposition) => {
        // Format compact expressions, and preserve the user's own spacing and caret in drafts.
        displayOffsets = /\s/.test(state.expression) ? null : [0];
        input.value = displayOffsets ? formatExpressionForDisplay(state.expression, locale, displayOffsets) : state.expression;
        lastDisplayValue = input.value;
        if (typeof rawcursorposition === "number") {
            const displayposition = displayOffsetAt(rawcursorposition);
            input.setSelectionRange(displayposition, displayposition);
        }
    };
    const rawOffsetAt = (offset) => displayOffsets?.[offset] ?? offset;
    const isCaretAtEnd = () => input.selectionStart === input.value.length && input.selectionEnd === input.value.length;
    const roundTripNumber = (value) => Object.is(value, -0) ? "-0" : String(value);
    // Only completed results have an associated number. A continuation writes it into the editable expression.
    const continuationExpression = () => state.completedValue === null ? state.expression : roundTripNumber(state.completedValue);
    const renderEditedExpression = (expression, rawCaret = expression.length) => {
        status.clear();
        const changed = expression !== state.expression;
        state.expression = expression;
        state.completedValue = null;
        state.placeholderZero = false;
        renderExpression(rawCaret);
        if (changed) {
            percentageError = "";
            setError("");
        }
        return changed;
    };
    const resetExpression = () => {
        percentageError = "";
        renderEditedExpression("0");
        state.placeholderZero = true;
    };

    const insertAtCursor = (text, replaceExpression = false) => {
        if (replaceExpression) {
            renderEditedExpression(text);
            return;
        }
        const start = rawOffsetAt(input.selectionStart || 0);
        const end = rawOffsetAt(input.selectionEnd || 0);
        if (!text && start === end) {
            renderExpression(start);
            return;
        }
        renderEditedExpression(state.expression.substring(0, start) + text + state.expression.substring(end), start + text.length);
    };
    const insertEntry = (text) => {
        const entryCharacter = isEntryCharacter(text);
        const completed = state.completedValue !== null;
        if (!completed && state.expression === "0" && entryCharacter) {
            renderEditedExpression(text === "." || text === "," ? "0" + locale.decimalSeparator : text);
            return;
        }
        const atEnd = isCaretAtEnd();
        if (completed && text === "!" && atEnd) {
            renderEditedExpression(continuationExpression() + text);
            return;
        }
        // Lowercase e can start a function or constant. Uppercase E continues a number's exponent.
        const identifierStart = /^[a-z]$/i.test(text) && text !== "E";
        // A selection or a caret inside the result signals an edit rather than a new calculation.
        const startsExpression = (state.placeholderZero && identifierStart) || (completed && (entryCharacter || identifierStart));
        insertAtCursor(text, atEnd && startsExpression);
    };
    const deleteAtCursor = (direction) => {
        let start = rawOffsetAt(input.selectionStart || 0);
        let end = rawOffsetAt(input.selectionEnd || 0);

        if (input.selectionStart === input.selectionEnd) {
            if (direction === "backward" && start > 0) {
                start -= 1;
            } else if (direction === "forward" && end < state.expression.length) {
                end += 1;
            } else {
                return;
            }
        }

        if (start === end) {
            renderExpression(start);
            return;
        }
        renderEditedExpression(state.expression.substring(0, start) + state.expression.substring(end), start);
    };
    const toggleSign = () => {
        const value = continuationExpression().trim();
        if (!value) {
            renderEditedExpression("-");
            return;
        }
        renderEditedExpression(value.charAt(0) === "-" ? value.slice(1) : "-" + value);
    };
    const applyUnaryOperation = (operationName) => {
        const baseValue = continuationExpression().trim();
        if (!baseValue) {
            setError(messages.errorinvalidexpression || "Error");
            return;
        }
        let prefix;
        let suffix = ")";
        if (operationName === "reciprocal") {
            prefix = "1/(";
        } else if (operationName === "square") {
            prefix = "(";
            suffix = ")^2";
        } else if (operationName === "sqrt") {
            prefix = "sqrt(";
        } else {
            return;
        }

        let missingOperand = false;
        try {
            missingOperand = state.completedValue === null && isCaretAtEnd() && needsTrailingOperand(baseValue, true);
        } catch (exception) {
            setError(messages[exception.message] || messages.errorinvalidexpression || "Error");
            return;
        }
        if (missingOperand && operationName !== "sqrt") {
            // The reciprocal and square must act as a single operand under the surrounding operator.
            prefix = "(" + prefix;
            suffix += ")";
        }

        const selectPlaceholder = state.placeholderZero || missingOperand;
        const before = missingOperand ? state.expression : "";
        const operand = missingOperand ? "0" : baseValue;
        renderEditedExpression(before + prefix + operand + suffix);
        if (selectPlaceholder) {
            const start = before.length + prefix.length;
            input.setSelectionRange(displayOffsetAt(start), displayOffsetAt(start + operand.length));
        }
    };
    const beginFunction = (functionText) => {
        const expression = continuationExpression().trim();
        const functionName = functionText.slice(0, -1);

        if (state.completedValue === null && (expression === "" || expression === "0")) {
            renderEditedExpression(functionText);
        } else if (/[+\-*/^(,;]$/.test(expression)) {
            renderEditedExpression(state.expression + functionText);
        } else {
            renderEditedExpression(functionName === "pow"
                ? "pow(" + expression + ";"
                : functionText + expression + ")");
        }
    };
    const clearCurrentEntry = () => {
        const normalized = normalizeScientificExpression(state.expression);
        // If grouping is invalid, use compact offsets only to locate the draft entry, never to rewrite its prefix.
        const compact = normalized ?? state.expression.replace(/\s+/g, "");
        const draft = compact.replace(/([+\-*/^])[.,]$/, "$1");
        let end = 0;
        try {
            const tokens = tokenize(draft, true);
            let index = tokens.length - (tokens.at(-1)?.type === "number" ? 2 : 1);
            const boundary = tokens[index];
            if (isOperatorCharacter(boundary?.value)) {
                // Both unary and binary signs before the mantissa stay, as for ordinary decimal entries.
                end = boundary.sourceIndex + 1;
                // A malformed exponent can lex as a number, an identifier, and separate signs.
                while (tokens[index]?.value === "+" || tokens[index]?.value === "-") {
                    index -= 1;
                }
                if (tokens[index]?.value.toLowerCase() === "e" && tokens[index - 1]?.type === "number") {
                    end = 0;
                }
            } else if (boundary?.type === "operator" && ["(", ","].includes(boundary.value)) {
                const prefix = draft.slice(0, boundary.sourceIndex + 1);
                // Keep an open grouping or function argument only when the parser recognizes the prefix.
                if (needsTrailingOperand(prefix)) {
                    end = prefix.length;
                }
            }
        } catch {
            // An unrecognized draft has no reliable entry boundary.
        }
        if (end === 0) {
            resetExpression();
        } else if (end < compact.length) {
            if (normalized === null) {
                const rawEnd = [...state.expression.matchAll(/\S/g)][end - 1].index + 1;
                renderEditedExpression(state.expression.slice(0, rawEnd));
            } else {
                renderEditedExpression(draft.slice(0, end));
            }
        }
    };
    const insertOperator = (value) => {
        if (!isCaretAtEnd()) {
            insertAtCursor(value);
            return;
        }
        const expression = state.expression.trimEnd();
        if ((expression === "" || expression.trimStart() === "0") && value === "-") {
            renderEditedExpression("-");
            return;
        }
        if (state.completedValue !== null) {
            renderEditedExpression(continuationExpression() + value);
            return;
        }
        const trailingOperators = /[+\-*/^](?:\s*[+\-*/^])*$/;
        if (trailingOperators.test(expression)) {
            if (value === "-") {
                insertAtCursor(value);
                return;
            }
            renderEditedExpression(expression.replace(trailingOperators, value) + state.expression.slice(expression.length));
            return;
        }
        insertAtCursor(value);
    };
    const applyPercent = () => {
        try {
            const normalizedExpression = scientificExpressionForCalculation(continuationExpression());
            const operand = getTrailingPercentOperand(normalizedExpression, angleMode);
            let result;
            if (operand) {
                const {leftExpression, operator, rightValue} = operand;
                const leftValue = evaluateExpression(leftExpression, angleMode);
                const percentValue = (operator === "+" || operator === "-")
                    ? percentOf(leftValue, rightValue)
                    : (rightValue / 100);
                result = leftExpression + operator + roundTripNumber(percentValue);
                // The scaled operand can leave the calculation undefined, for example when it is a zero divisor.
                evaluateExpression(result, angleMode);
            } else {
                const currentValue = evaluateExpression(normalizedExpression, angleMode);
                result = roundTripNumber(currentValue / 100);
            }
            percentageError = "";
            if (!renderEditedExpression(result)) {
                setError("");
            }
            if (!operand) {
                status.post("resultannouncement", input.value);
            }
        } catch (exception) {
            percentageError = messages[exception.message] || messages.errorinvalidexpression || "Error";
            setError(percentageError);
        }
    };
    const runEvaluation = () => {
        if (percentageError) {
            // Until the draft changes or percentage succeeds, Equals must not evaluate the unscaled expression.
            setError(percentageError);
            return;
        }
        try {
            const expression = scientificExpressionForCalculation(state.expression);
            const value = state.completedValue ?? evaluateExpression(expression, angleMode);
            const formattedValue = formatResult(value, locale, true);
            const rawFormattedValue = formatResult(value, locale, false);
            operation.textContent = formatExpressionForDisplay(expression, locale) + " =";
            state.completedValue = value;
            state.placeholderZero = false;
            addHistory(historyNode, historyItems, expression, formattedValue);
            status.post("resultannouncement", formattedValue);
            state.expression = rawFormattedValue;
            renderExpression(state.expression.length);
            setError("");
        } catch (exception) {
            setError(messages[exception.message] || messages.errorinvalidexpression || "Error");
        }
    };
    const insertValue = (value) => {
        if (isOperatorCharacter(value)) {
            insertOperator(value);
        } else {
            insertEntry(value);
        }
    };
    const adjustMemory = (direction) => {
        try {
            const current = state.completedValue ??
                evaluateExpression(scientificExpressionForCalculation(state.expression), angleMode);
            memoryValue = ensureFinite((memoryValue === null ? 0 : memoryValue) + (direction * current));
            if (errorFromMemory) {
                setError(percentageError);
            }
            status.post("memoryannouncement", formatResult(memoryValue, locale, true));
        } catch (exception) {
            setError(messages[exception.message] || messages.errorinvalidexpression || "Error", true);
        }
    };
    const recallMemory = () => {
        if (memoryValue === null) {
            status.post("memoryempty");
            return;
        }
        const exact = localizeCanonicalNumber(roundTripNumber(memoryValue), locale, false);
        const replace = state.completedValue !== null || state.placeholderZero;
        let text = exact;
        if (!replace) {
            const start = rawOffsetAt(input.selectionStart || 0);
            const end = rawOffsetAt(input.selectionEnd || 0);
            const prefix = state.expression.slice(0, start);
            const draft = normalizeScientificExpression(prefix + exact + state.expression.slice(end));
            const literal = exact.replace(/^-/, "");
            const position = prefix.replace(/\s/g, "").length + exact.length - literal.length;
            // Use the rounded insertion when recall edits part of a number instead of inserting a whole operand.
            const complete = draft && Array.from(draft.matchAll(SCIENTIFIC_TOKEN_PATTERN)).some(token =>
                token.index === position && token[0] === literal
            );
            if (!complete) {
                text = formatResult(memoryValue, locale, false);
            }
        }
        insertAtCursor(text, replace);
        status.post("memoryrecalled");
    };
    const setAngleMode = (value) => {
        angleMode = value;
        toggles.forEach((toggle) => {
            const isActive = toggle.getAttribute("data-value") === value;
            toggle.classList.toggle("is-active", isActive);
            toggle.setAttribute("aria-pressed", String(isActive));
        });
    };
    const actionHandlers = {
        insert: insertValue,
        func: beginFunction,
        clear: () => {
            operation.textContent = "";
            resetExpression();
        },
        "clear-entry": clearCurrentEntry,
        "history-clear": () => {
            clearHistory(historyNode, historyItems);
            status.post("historycleared");
        },
        backspace: () => {
            deleteAtCursor("backward");
        },
        sign: toggleSign,
        unary: applyUnaryOperation,
        percent: () => {
            applyPercent();
        },
        evaluate: runEvaluation,
        "memory-clear": () => {
            memoryValue = null;
            status.post("memorycleared");
        },
        "memory-add": () => adjustMemory(1),
        "memory-subtract": () => adjustMemory(-1),
        "memory-recall": recallMemory,
        "angle-mode": setAngleMode,
    };

    const guardedActions = Object.fromEntries(Object.entries(actionHandlers).map(([action, handler]) => [action, (value) => {
        if (reconcileInput()) {
            status.clear();
            handler(value);
        }
    }]));
    bindCalculatorButtons(root, input, guardedActions);

    const beginComposition = () => {
        composing = true;
    };
    input.addEventListener("compositionstart", beginComposition);
    input.addEventListener("compositionupdate", beginComposition);
    input.addEventListener("compositionend", (event) => {
        const committedText = composing && event.data !== "";
        composing = false;
        reconcileInput(committedText);
    });
    input.addEventListener("input", (event) => {
        if (!event.isComposing) {
            // Some browsers send a final input after compositionend. An unchanged value is already adopted.
            const compositionInput = ["insertCompositionText", "insertFromComposition"].includes(event.inputType);
            reconcileInput(event.isTrusted && !compositionInput);
        }
    });

    input.addEventListener("keydown", (event) => {
        // The key that closes an IME can arrive after compositionend with isComposing already false.
        if (event.defaultPrevented || event.isComposing || event.keyCode === 229 ||
                event.ctrlKey || event.altKey || event.metaKey || !reconcileInput()) {
            return;
        }
        // Only calculator shortcuts cancel the browser default. Native edits are adopted by the input handler.
        if (/^[0-9]$/.test(event.key)) {
            event.preventDefault();
            insertEntry(event.key);
            return;
        }
        if (/^[a-zA-Z]$/.test(event.key) || ["(", ")", "!"].includes(event.key)) {
            event.preventDefault();
            insertEntry(event.key);
            return;
        }
        if (isOperatorCharacter(event.key)) {
            event.preventDefault();
            insertOperator(event.key);
            return;
        }
        if (event.key === "%") {
            event.preventDefault();
            applyPercent();
            return;
        }
        if (event.key === "." || event.key === ",") {
            event.preventDefault();
            insertEntry(locale.decimalSeparator);
            return;
        }
        if (event.key === "Backspace") {
            event.preventDefault();
            deleteAtCursor("backward");
            return;
        }
        if (event.key === "Delete") {
            event.preventDefault();
            deleteAtCursor("forward");
            return;
        }
        if (event.key === "Enter" || event.key === "=") {
            event.preventDefault();
            runEvaluation();
            return;
        }
        if (event.key === "Escape") {
            event.preventDefault();
            operation.textContent = "";
            resetExpression();
        }
    });

    input.addEventListener("copy", (event) => {
        if (!reconcileInput()) {
            return;
        }
        event.preventDefault();
        event.clipboardData.setData("text/plain", normalizeScientificExpression(state.expression) ?? state.expression);
    });

    input.addEventListener("paste", (event) => {
        const text = event.clipboardData.getData("text/plain");
        if (!text || !reconcileInput()) {
            return;
        }
        event.preventDefault();
        // A single-line input strips line breaks. Retain them as tabs to avoid joining pasted digits.
        const pastedExpression = text.replace(/\r\n|[\r\n]/g, "\t");
        // Replace the initial zero (or a previous result) when pasting a new expression.
        const replaceExpression = (state.completedValue === null && state.expression === "0") ||
            (state.completedValue !== null && /^\s*[\d.,(a-z-]/i.test(pastedExpression));
        insertAtCursor(pastedExpression, replaceExpression);
    });

    renderHistory(historyNode, historyItems);
    operation.textContent = "";
    renderExpression(state.expression.length);
};

const bindStandardCalculator = (root, locale) => {
    const input = root.querySelector('[data-region="display"]');
    const operation = root.querySelector('[data-region="operation"]');
    const pendingDescription = root.querySelector('[data-region="pending-operation"]');
    const error = root.querySelector('[data-region="error"]');
    const status = createStatusAnnouncer(root.querySelector('[data-region="announcement"]'));
    const historyNode = root.querySelector('[data-region="history"]');
    let historyItems = [];
    let memoryValue = null;

    const state = {
        accumulator: null,
        pendingOperator: null,
        rawValue: "0",
        // The numeric value behind the formatted operand, discarded when the user edits it.
        displayNumber: null,
        overwriteDisplay: true,
        // A recalled or transformed operand is ready to use even when the next digit will replace it.
        operandEntered: false,
        justEvaluated: false,
        lastOperator: null,
        lastOperand: null,
    };

    let lastDisplayValue = input.value;
    let composing = false;
    let percentageError = "";
    const setOperationText = (text, description = "") => {
        operation.textContent = text;
        if (pendingDescription.textContent !== description) {
            pendingDescription.textContent = description;
        }
    };
    const normalizeOperand = (text, offsets, editing = false) => {
        const trimmed = text.trim();
        let value = trimmed;
        let grouping = "";
        // A decimal separator can disambiguate correctly grouped numbers pasted from another locale.
        if (/^[+-]?(?:\d{1,3}(?:,\d{3})+\.\d+|\d{1,3}(?:\.\d{3})+,\d+)(?:e[+-]?\d+)?$/i.test(value)) {
            grouping = value.lastIndexOf(".") > value.lastIndexOf(",") ? "," : ".";
            value = value.replaceAll(grouping, "");
        }
        if (!/^[+-]?(?:(?:\d+|\d{1,3}(?:[ \u00a0\u202f]\d{3})+)(?:[.,]\d*)?|[.,]\d+)(?:e[+-]?\d+)?$/i.test(value)) {
            return null;
        }
        if (offsets) {
            const start = text.length - text.trimStart().length;
            const end = start + trimmed.length;
            const leadingDecimal = !editing && /^[+-]?[.,]/.test(trimmed) ? start + (/^[+-]/.test(trimmed) ? 1 : 0) : -1;
            let rawOffset = 0;
            offsets.push(rawOffset);
            for (let index = 0; index < text.length; index += 1) {
                const char = text[index];
                if (index >= start && index < end && char !== grouping && !/[ \u00a0\u202f]/.test(char) &&
                        !(!editing && index === start && char === "+")) {
                    // A leading decimal gains a zero, with both characters to the left of the next caret.
                    rawOffset += index === leadingDecimal ? 2 : 1;
                }
                offsets.push(rawOffset);
            }
        }
        const ungrouped = value.replace(/[ \u00a0\u202f]/g, "").replace(",", ".");
        return editing ? ungrouped : ungrouped.replace(/^\+/, "").replace(/^(-?)\./, (_, sign) => sign + "0.");
    };
    const reportError = (key) => {
        status.clear();
        updateError(error, messages[key] || messages.errorinvalidexpression || "Error");
    };
    const updateOperandError = () => {
        const draft = state.rawValue.trim();
        const incomplete = /^[+-]?[.,]?$/.test(draft) || (/e[+-]?$/i.test(draft) && normalizeOperand(draft + "0") !== null);
        if (incomplete || normalizeOperand(draft) !== null) {
            updateError(error, "");
        } else {
            reportError("errorinvalidnumber");
        }
    };
    const adoptOperand = (text, overwriteDisplay = false, displayNumber = null) => {
        status.clear();
        const operand = normalizeOperand(text) ?? text;
        if (operand !== state.rawValue) {
            percentageError = "";
        }
        state.rawValue = operand;
        state.displayNumber = displayNumber;
        state.overwriteDisplay = overwriteDisplay;
        state.operandEntered = true;
        state.justEvaluated = false;
        state.lastOperator = null;
        state.lastOperand = null;
        if (state.pendingOperator === null) {
            state.accumulator = null;
            setOperationText("");
        }
        if (!percentageError) {
            updateOperandError();
        }
    };
    const reconcileInput = (nativeEdit = false) => {
        if (composing) {
            return false;
        }
        if (nativeEdit || input.value !== lastDisplayValue) {
            lastDisplayValue = input.value;
            adoptOperand(lastDisplayValue);
        }
        return true;
    };
    const syncDisplay = (rawCaret) => {
        const value = normalizeOperand(state.rawValue);
        state.rawValue = value ?? state.rawValue;
        input.value = value === null ? state.rawValue : localizeCanonicalNumber(value, locale, true);
        lastDisplayValue = input.value;
        let caret = rawCaret ?? input.value.length;
        if (value !== null && rawCaret !== undefined) {
            caret = 0;
            for (let rawOffset = 0; rawOffset < rawCaret && caret < input.value.length; caret += 1) {
                if (input.value[caret] !== locale.groupSeparator) {
                    rawOffset += 1;
                }
            }
        }
        input.setSelectionRange(caret, caret);
    };
    const operandSelection = () => {
        const offsets = [];
        const value = normalizeOperand(input.value, offsets, true);
        const start = input.selectionStart || 0;
        const end = input.selectionEnd || 0;
        return {
            text: value ?? input.value,
            start: value === null ? start : offsets[start],
            end: value === null ? end : offsets[end],
            selected: start !== end,
            editing: start !== end || end !== input.value.length,
        };
    };
    const replaceOperandRange = ({text, start, end}, inserted) => {
        const draft = text.slice(0, start) + inserted + text.slice(end);
        const offsets = [];
        const value = normalizeOperand(draft, offsets);
        adoptOperand(value ?? draft);
        const caret = start + inserted.length;
        syncDisplay(value === null ? caret : offsets[caret]);
    };
    const insertionRange = () => {
        const range = operandSelection();
        return state.overwriteDisplay && !range.editing ? {text: "", start: 0, end: 0} : range;
    };
    const renderOperation = () => {
        if (state.pendingOperator && state.accumulator !== null) {
            const firstOperand = formatResult(state.accumulator, locale, true);
            const operatorButton = root.querySelector(`button[data-action="insert"][data-value="${state.pendingOperator}"]`);
            const operatorLabel = operatorButton.getAttribute("aria-label");
            setOperationText(firstOperand + state.pendingOperator, `${firstOperand}, ${operatorLabel}.`);
        } else {
            setOperationText("");
        }
    };
    const setDisplayNumber = (value) => {
        state.rawValue = numberToString(value);
        state.displayNumber = value;
        syncDisplay();
    };
    const currentNumber = () => {
        const value = normalizeOperand(state.rawValue);
        if (value === null) {
            throw new Error("errorinvalidnumber");
        }
        const parsed = ensureFinite(Number(value));
        return state.displayNumber ?? parsed;
    };
    const computeBinary = (left, operatorSymbol, right) => {
        switch (operatorSymbol) {
            case "+": return ensureFinite(left + right);
            case "-": return ensureFinite(left - right);
            case "*": return ensureFinite(left * right);
            case "/":
                if (right === 0) {
                    throw new Error("errordivisionbyzero");
                }
                return ensureFinite(left / right);
            default: throw new Error("errorinvalidexpression");
        }
    };
    const pushHistory = (expression, result) => addHistory(historyNode, historyItems, expression, result);

    const inputDigit = (value) => {
        const normalizedValue = value === "." || value === "," ? "." : value;
        const range = insertionRange();
        if (normalizedValue === "." && /[.,]/.test(range.text.slice(0, range.start) + range.text.slice(range.end))) {
            return;
        }
        if (range.text === "0" && range.start === 1 && normalizedValue !== ".") {
            range.start = 0;
        }
        const inserted = normalizedValue === "." && range.start === 0 && range.end === range.text.length
            ? "0." : normalizedValue;
        replaceOperandRange(range, inserted);
    };

    const applyOperator = (nextOperator) => {
        status.clear();
        if (percentageError) {
            reportError(percentageError);
            return;
        }
        try {
            const current = currentNumber();
            if (state.pendingOperator !== null && state.operandEntered) {
                const result = computeBinary(state.accumulator, state.pendingOperator, current);
                state.accumulator = result;
                setDisplayNumber(result);
            } else if (state.pendingOperator === null) {
                state.accumulator = current;
            }
        } catch (exception) {
            reportError(exception.message);
            return;
        }
        state.pendingOperator = nextOperator;
        state.overwriteDisplay = true;
        state.operandEntered = false;
        state.justEvaluated = false;
        state.lastOperator = null;
        state.lastOperand = null;
        updateError(error, "");
        renderOperation();
        input.setSelectionRange(input.value.length, input.value.length);
    };

    const applyEquals = () => {
        status.clear();
        if (percentageError) {
            reportError(percentageError);
            return;
        }
        try {
            const operand = currentNumber();
            if (state.pendingOperator !== null) {
                const left = state.accumulator;
                const result = computeBinary(left, state.pendingOperator, operand);
                const expression = formatResult(left, locale, true) + state.pendingOperator + formatResult(operand, locale, true);
                setDisplayNumber(result);
                setOperationText(expression + " =");
                pushHistory(expression, formatResult(result, locale, true));
                status.post("resultannouncement", formatResult(result, locale, true));
                state.lastOperator = state.pendingOperator;
                state.lastOperand = operand;
                state.pendingOperator = null;
                state.accumulator = result;
                state.overwriteDisplay = true;
                state.operandEntered = false;
                state.justEvaluated = true;
                updateError(error, "");
                return;
            }
            if (state.lastOperator !== null && state.lastOperand !== null) {
                const left = operand;
                const result = computeBinary(left, state.lastOperator, state.lastOperand);
                const expression = formatResult(left, locale, true) +
                    state.lastOperator +
                    formatResult(state.lastOperand, locale, true);
                setDisplayNumber(result);
                setOperationText(expression + " =");
                pushHistory(expression, formatResult(result, locale, true));
                status.post("resultannouncement", formatResult(result, locale, true));
                state.accumulator = result;
                state.justEvaluated = true;
                updateError(error, "");
                return;
            }
            updateError(error, "");
        } catch (exception) {
            reportError(exception.message);
        }
    };

    const applyPercent = () => {
        status.clear();
        const hasPendingOperation = state.pendingOperator !== null && state.accumulator !== null;
        try {
            const right = currentNumber();
            if (hasPendingOperation) {
                const percentValue = (state.pendingOperator === "+" || state.pendingOperator === "-")
                    ? percentOf(state.accumulator, right)
                    : right / 100;
                setDisplayNumber(percentValue);
                percentageError = "";
                state.overwriteDisplay = false;
                state.operandEntered = true;
                state.justEvaluated = false;
                updateError(error, "");
            } else {
                const percentValue = right / 100;
                adoptOperand(numberToString(percentValue), true, percentValue);
                syncDisplay();
            }
            status.post("percentageannouncement", input.value);
        } catch (exception) {
            if (hasPendingOperation) {
                percentageError = exception.message;
            }
            reportError(exception.message);
        }
    };

    const clearEntry = () => {
        percentageError = "";
        adoptOperand("0", true);
        state.operandEntered = false;
        syncDisplay();
    };

    const clearAll = () => {
        status.clear();
        percentageError = "";
        state.accumulator = null;
        state.pendingOperator = null;
        state.rawValue = "0";
        state.displayNumber = null;
        state.overwriteDisplay = true;
        state.operandEntered = false;
        state.justEvaluated = false;
        state.lastOperator = null;
        state.lastOperand = null;
        setOperationText("");
        updateError(error, "");
        syncDisplay();
    };

    const deleteAtCursor = (direction) => {
        const range = operandSelection();
        if (state.overwriteDisplay && !state.operandEntered && !state.justEvaluated && !range.editing) {
            return;
        }
        if (range.selected && range.start === range.end) {
            input.setSelectionRange(input.selectionStart, input.selectionStart);
            return;
        }
        if (!range.selected) {
            if (direction === "backward" && range.start > 0) {
                range.start -= 1;
            } else if (direction === "forward" && range.end < range.text.length) {
                range.end += 1;
            } else {
                return;
            }
        }
        replaceOperandRange(range, "");
    };

    const toggleDisplaySign = () => {
        if (state.rawValue === "-") {
            clearEntry();
            return;
        }
        if (!state.operandEntered && !state.justEvaluated) {
            // Start an editable operand while preserving any pending operation.
            adoptOperand("-");
            syncDisplay();
            return;
        }
        if (state.rawValue === "0") {
            return;
        }
        try {
            const current = currentNumber();
            adoptOperand(state.rawValue.startsWith("-") ? state.rawValue.slice(1) : "-" + state.rawValue, false, -current);
            syncDisplay();
        } catch (exception) {
            reportError(exception.message);
        }
    };

    const applyUnaryOperation = (operationName) => {
        try {
            const current = currentNumber();
            let result;
            if (operationName === "reciprocal") {
                if (current === 0) {
                    throw new Error("errordivisionbyzero");
                }
                result = 1 / current;
            }
            if (operationName === "square") {
                result = current * current;
            }
            if (operationName === "sqrt") {
                if (current < 0) {
                    throw new Error("errordomain");
                }
                result = Math.sqrt(current);
            }
            adoptOperand(numberToString(result), true, result);
            syncDisplay();
            status.post("resultannouncement", input.value);
        } catch (exception) {
            reportError(exception.message);
        }
    };
    const replaceOperandSign = (key) => {
        const range = operandSelection();
        const before = range.text.slice(0, range.start);
        const after = range.text.slice(range.end);
        if (/e$/i.test(before) && normalizeOperand(before + "0") !== null && /^[+-]?\d*$/.test(after)) {
            if (/^[+-]/.test(after)) {
                range.end += 1;
            }
            replaceOperandRange(range, key);
            return true;
        }
        if (key === "-" && range.editing && !before && (!after || /^(?:\d|[.,]\d)/.test(after))) {
            replaceOperandRange(range, key);
            return true;
        }
        return false;
    };
    const handleKeyboardKey = (key) => {
        if (/^[0-9]$/.test(key)) {
            inputDigit(key);
            return true;
        }
        if (key === "." || key === ",") {
            inputDigit(",");
            return true;
        }
        if ((key === "+" || key === "-") && replaceOperandSign(key)) {
            return true;
        }
        if (["+", "-", "*", "/"].includes(key)) {
            applyOperator(key);
            return true;
        }
        if (key === "Enter" || key === "=") {
            applyEquals();
            return true;
        }
        if (key === "%") {
            applyPercent();
            return true;
        }
        if (key === "Backspace") {
            deleteAtCursor("backward");
            return true;
        }
        if (key === "Delete") {
            deleteAtCursor("forward");
            return true;
        }
        if (key === "Escape") {
            clearAll();
            return true;
        }
        return false;
    };
    const recallMemory = () => {
        if (memoryValue === null) {
            status.post("memoryempty");
            return;
        }
        adoptOperand(numberToString(memoryValue), true, memoryValue);
        syncDisplay();
        status.post("memoryrecalled");
    };
    const updateMemory = (calculate) => {
        try {
            memoryValue = ensureFinite(calculate(currentNumber()));
            if (!percentageError) {
                updateError(error, "");
            }
            status.post("memoryannouncement", formatResult(memoryValue, locale, true));
        } catch (exception) {
            reportError(exception.message);
        }
    };
    const storeMemory = () => updateMemory(current => current);
    const adjustMemory = (direction) => updateMemory(current => (memoryValue ?? 0) + direction * current);
    const actionHandlers = {
        insert: (value) => {
            if (isOperatorCharacter(value)) {
                applyOperator(value);
            } else {
                inputDigit(value);
            }
        },
        evaluate: applyEquals,
        percent: applyPercent,
        "clear-entry": clearEntry,
        clear: clearAll,
        "history-clear": () => {
            clearHistory(historyNode, historyItems);
            status.post("historycleared");
        },
        backspace: () => deleteAtCursor("backward"),
        sign: toggleDisplaySign,
        unary: applyUnaryOperation,
        "memory-clear": () => {
            memoryValue = null;
            status.post("memorycleared");
        },
        "memory-recall": recallMemory,
        "memory-store": storeMemory,
        "memory-add": () => adjustMemory(1),
        "memory-subtract": () => adjustMemory(-1),
    };

    const guardedActions = Object.fromEntries(Object.entries(actionHandlers).map(([action, handler]) => [action, (value) => {
        if (reconcileInput()) {
            status.clear();
            handler(value);
        }
    }]));
    bindCalculatorButtons(root, input, guardedActions);

    const beginComposition = () => {
        composing = true;
    };
    input.addEventListener("compositionstart", beginComposition);
    input.addEventListener("compositionupdate", beginComposition);
    input.addEventListener("compositionend", (event) => {
        const committedText = composing && event.data !== "";
        composing = false;
        reconcileInput(committedText);
    });
    input.addEventListener("input", (event) => {
        if (!event.isComposing) {
            const compositionInput = ["insertCompositionText", "insertFromComposition"].includes(event.inputType);
            reconcileInput(event.isTrusted && !compositionInput);
        }
    });

    const shortcuts = new Map([
        ["c", guardedActions.clear],
        ["s", guardedActions["memory-store"]],
        ["r", guardedActions["memory-recall"]],
    ]);
    input.addEventListener("keydown", (event) => {
        if (event.defaultPrevented || composing || event.isComposing || event.keyCode === 229 ||
                event.ctrlKey || event.altKey || event.metaKey) {
            return;
        }
        const shortcut = shortcuts.get(event.key.toLowerCase());
        if (shortcut) {
            // Consume held keys without inserting letters or repeating the action.
            event.preventDefault();
            if (!event.repeat) {
                shortcut();
            }
        } else if (reconcileInput() && handleKeyboardKey(event.key)) {
            event.preventDefault();
        }
    });
    input.addEventListener("copy", (event) => {
        if (!reconcileInput()) {
            return;
        }
        event.preventDefault();
        const start = input.selectionStart || 0;
        const end = input.selectionEnd || 0;
        if (start !== end && (start !== 0 || end !== input.value.length)) {
            event.clipboardData.setData("text/plain", input.value.slice(start, end));
            return;
        }
        const value = normalizeOperand(state.rawValue);
        event.clipboardData.setData("text/plain", value === null ? input.value : localizeCanonicalNumber(value, locale, false));
    });
    input.addEventListener("paste", (event) => {
        const text = event.clipboardData.getData("text/plain");
        if (!text || !reconcileInput()) {
            return;
        }
        event.preventDefault();
        // Keep pasted line boundaries as invalid internal whitespace in the single-line field.
        replaceOperandRange(insertionRange(), text.replace(/[\r\n]/g, "\t"));
    });

    renderHistory(historyNode, historyItems);
    syncDisplay();
};

export const init = async(config) => {
    await loadStrings();
    const root = document.getElementById(config.elementid);
    if (!root) {
        return;
    }
    const locale = createLocale(config.decimalseparator);
    if (config.mode === "scientific") {
        bindScientificCalculator(root, locale);
    } else {
        bindStandardCalculator(root, locale);
    }
};
