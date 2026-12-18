// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13;

library JSONStrings {
    bytes4 private constant CONTROL_PREFIX = "\\u00";
    bytes16 private constant HEX_DIGITS = "0123456789abcdef";

    /// @notice Escapes the contents of one UTF-8 JSON string.
    function escape(string memory value) internal pure returns (string memory) {
        bytes memory input = bytes(value);
        uint256 outputLength = input.length;
        for (uint256 i; i < input.length; ++i) {
            bytes1 c = input[i];
            if (c < 0x20) {
                outputLength += 5;
            } else if (c == '"' || c == "\\") {
                ++outputLength;
            }
        }
        if (outputLength == input.length) return value;

        bytes memory output = new bytes(outputLength);
        uint256 cursor;
        // The first pass counts every byte the write cursor will consume.
        unchecked {
            for (uint256 i; i < input.length; ++i) {
                bytes1 c = input[i];
                if (c < 0x20) {
                    for (uint256 j; j < CONTROL_PREFIX.length; ++j) {
                        output[cursor++] = CONTROL_PREFIX[j];
                    }
                    output[cursor++] = HEX_DIGITS[uint8(c) >> 4];
                    c = HEX_DIGITS[uint8(c) & 15];
                } else if (c == '"' || c == "\\") {
                    output[cursor++] = "\\";
                }
                output[cursor++] = c;
            }
        }
        return string(output);
    }
}
