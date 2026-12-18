// SPDX-License-Identifier: MIT
pragma solidity >=0.8.13;

import {Base64} from "./Base64.sol";
import {JSONStrings} from "./JSONStrings.sol";
import {ToString} from "./ToString.sol";

library TokenMedia {
    // Fifty years after the original Terraforms deployment.
    uint256 internal constant ONCHAIN_MEDIA_AFTER = 3_217_597_089;

    string internal constant HTML_PREFIX = "data:text/html;charset=utf-8;base64,";
    string internal constant SVG_PREFIX = "data:image/svg+xml;base64,";
    string internal constant JSON_PREFIX = "data:application/json;base64,";

    function html(string memory svgMain, string memory animations, string memory script)
        internal
        pure
        returns (string memory)
    {
        return string.concat(
            "<html><head><meta charset='UTF-8'><style>html,body,svg{margin:0;padding:0; height:100%;text-align:center;}</style></head><body>",
            svgMain,
            animations,
            "</style>",
            script,
            "</svg></body></html>"
        );
    }

    function dataURI(string memory prefix, string memory payload) internal pure returns (string memory) {
        return string.concat(prefix, Base64.encode(bytes(payload)));
    }

    /// @dev Returns the hosted URI escaped for insertion into a JSON string.
    function hostedURI(string memory base, uint256 tokenId) internal pure returns (string memory) {
        return string.concat(JSONStrings.escape(base), ToString.toString(tokenId));
    }
}
