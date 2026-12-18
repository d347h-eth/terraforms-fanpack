// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {OwnableUpgradeable} from "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import {ITerraformsSVG} from "./interfaces/ITerraformsSVG.sol";
import {AnimParams, SVGParams, Activation} from "./lib/Types.sol";
import {ToString} from "./lib/ToString.sol";
import {V1_LOCK_AT} from "./lib/V1Lock.sol";

/// @notice Interface for retrieving custom fonts
interface ITerraformsCharacters {
    function font(uint256) external view returns (string memory);
}

/// @author xaltgeist, with code direction and consultation from 113
/// @title SVG generation for the Terraforms contract, version 1.1
/// @dev Terraforms SVGs are generated on-demand; Terraforms are not stored
contract TerraformsSVG_v1_1 is
    ITerraformsSVG,
    Initializable,
    UUPSUpgradeable,
    OwnableUpgradeable
{
    using ToString for uint256;
    using ToString for int256;

    /// @notice Struct for tracking state of the URI generator
    struct CTX {
        uint256 val; // Current character being drawn
        string char; // current character
        string class; // CSS class to apply to current character
        string[32] colBuf; // Buffer for compiling columns of SVG elems
        string[32] rowBuf; // Buffer for compiling rows of SVG elems
        string[3] iterBuf; // Reusable buffer for compiling in loops
        AnimParams a; // Animation parameters
    }

    // CSS class selectors to be used to apply styling to individual characters
    string[11] classes;

    string public version;
    uint public deployTimestamp;
    bool public isLocked;

    // Upgrades close at the shared V1 deadline, or sooner if locked.
    modifier notLocked() {
        require(isLocked == false, "Terraforms SVG: Contract is locked");
        require(
            block.timestamp < V1_LOCK_AT,
            "Terraforms SVG: Contract is locked"
        );
        _;
    }

    /* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * *
     * INITIALIZER
     * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize() public initializer {
        __Ownable_init();
        version = "Version 1.0";
        deployTimestamp = block.timestamp;
        classes = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j"];
    }

    function _authorizeUpgrade(
        address newImplementation
    ) internal override onlyOwner notLocked {}

    /* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * *
     * PUBLIC: READ FUNCTIONS
     * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
    /// @notice Returns the token SVG
    /// @param p is a SVGParams struct passed from TerraformsData
    /// @param a is an AnimParams struct passed from TerraformsData
    /// @return svgMain opening svg tag and css declarations except keyframes
    /// @return animations css animations
    /// @return script closing svg tag and svg elements
    function makeSVG(
        SVGParams memory p,
        AnimParams memory a
    )
        public
        view
        returns (
            string memory svgMain,
            string memory animations,
            string memory script
        )
    {
        CTX memory ctx;

        // Certain fonts are bold
        string memory boldString;
        if (p.biome < 14 || (p.biome > 33 && p.biome < 37)) {
            boldString = "font-weight:bold;";
        }

        //Start SVG string and create style elem for inline styling
        string memory svgHeader = string(
            abi.encodePacked(
                "<svg version='2.0' encoding='utf-8' viewBox='0 0 388 560' preserveAspectRatio='xMidYMid' xmlns:xlink='http://www.w3.org/1999/xlink' xmlns='http://www.w3.org/2000/svg'><style>@font-face {font-family:'MathcastlesRemix-Regular';font-display:block;src:url(data:application/font-woff2;charset=utf-8;base64,",
                ITerraformsCharacters(
                    0xC9e417B7e67E387026161E50875D512f29630D7B
                ).font(p.font),
                ") format('woff');}.meta{width:388px;height:560px;}.r{box-sizing: border-box;width:388px;height:560px;padding:24px;font-size:",
                p.fontSize.toString(),
                "px;",
                boldString,
                "display:grid;grid-template-columns:repeat(32, 3%);grid-template-rows: repeat(32, 16px);grid-gap: 0px;justify-content: space-between;}p{font-family:'MathcastlesRemix-Regular',monospace;margin:0;text-align: center;display:flex;justify-content:center;align-items:center;}",
                generateCSSColors(p.zoneColors),
                "</style><foreignObject x='0' y='0' width='388' height='560'><div class='meta' xmlns='http://www.w3.org/1999/xhtml'><div class='r'>"
            )
        );

        uint256 col;
        // Assemble rows of SVG
        for (uint256 row; row < 32; row++) {
            // Step through uint[32][32] of indices into char array
            for (col = 0; col < 32; col++) {
                ctx.val = p.heightmapIndices[row][col];
                // Index into base char array and get associated class
                // If index > 8, we're at the background so use a space
                ctx.char = ctx.val < 9 ? p.chars[ctx.val] : "&#160;";
                ctx.class = classes[ctx.val];
                // Encode each char in the row in a <p> tag
                ctx.colBuf[col] = string(
                    abi.encodePacked(
                        "<p class='",
                        ctx.class,
                        "'>",
                        ctx.char,
                        "</p>"
                    )
                );
            }

            // Compile the columns of this row into the row buffer
            for (uint256 i; i < 3; i++) {
                ctx.iterBuf[i] = string(
                    abi.encodePacked(
                        ctx.colBuf[i * 10],
                        ctx.colBuf[i * 10 + 1],
                        ctx.colBuf[i * 10 + 2],
                        ctx.colBuf[i * 10 + 3],
                        ctx.colBuf[i * 10 + 4],
                        ctx.colBuf[i * 10 + 5],
                        ctx.colBuf[i * 10 + 6],
                        ctx.colBuf[i * 10 + 7],
                        ctx.colBuf[i * 10 + 8],
                        ctx.colBuf[i * 10 + 9]
                    )
                );
            }
            // Compile the last few columns into the row buffer
            ctx.rowBuf[row] = string(
                abi.encodePacked(
                    ctx.iterBuf[0],
                    ctx.iterBuf[1],
                    ctx.iterBuf[2],
                    ctx.colBuf[30],
                    ctx.colBuf[31]
                )
            );
        }

        // Compile the rows into single string
        for (uint256 i; i < 3; i++) {
            ctx.iterBuf[i] = string(
                abi.encodePacked(
                    ctx.rowBuf[i * 10],
                    ctx.rowBuf[i * 10 + 1],
                    ctx.rowBuf[i * 10 + 2],
                    ctx.rowBuf[i * 10 + 3],
                    ctx.rowBuf[i * 10 + 4],
                    ctx.rowBuf[i * 10 + 5],
                    ctx.rowBuf[i * 10 + 6],
                    ctx.rowBuf[i * 10 + 7],
                    ctx.rowBuf[i * 10 + 8],
                    ctx.rowBuf[i * 10 + 9]
                )
            );
        }

        // Compile the main SVG, leaving the <style> tag open for the keyframes
        svgMain = string(
            abi.encodePacked(
                svgHeader,
                ctx.iterBuf[0],
                ctx.iterBuf[1],
                ctx.iterBuf[2],
                ctx.rowBuf[30],
                ctx.rowBuf[31],
                "</div></div></foreignObject><style>body, svg{overflow-x:hidden; overflow-y: hidden; margin:0; padding:0}"
            )
        );
        // Generate CSS animation, keyframes and JavaScript
        animations = generateAnimations(a, p.zoneColors);
        script = generateScript(a, p);
    }

    /// @notice generates CSS for coloring characters at each height value
    /// @param colors the color scheme of the token's zone
    /// @return a string representing the SVG's style declarations
    function generateCSSColors(
        string[10] memory colors
    ) public view returns (string memory) {
        string[11] memory buf;
        // Generate CSS style declarations and class assignments for each color
        for (uint256 i; i < 10; i++) {
            buf[i] = setCSSColor(classes[i], colors[i]);
        }
        // Set the background color to the last color in the array
        buf[10] = string(
            abi.encodePacked(".r{background-color:", colors[9], ";}")
        );
        return
            string(
                abi.encodePacked(
                    buf[0],
                    buf[1],
                    buf[2],
                    buf[3],
                    buf[4],
                    buf[5],
                    buf[6],
                    buf[7],
                    buf[8],
                    buf[9],
                    buf[10]
                )
            );
    }

    /// @notice Generates style definitions for all classes in SVG
    /// @param a the animation parameters
    /// @param colors the color scheme of the token's zone
    /// @return a string representing the SVG's animation style declarations
    function generateAnimations(
        AnimParams memory a,
        string[10] memory colors
    ) public view returns (string memory) {
        string[10] memory buf;
        // classesAnimated is a uint with each digit representing an index
        // the digits are in descending order from right to left
        uint256 animated = a.classesAnimated;
        // Used for varying animation delay and duration
        uint256 multiplier;

        // Iterate through classes and check whether they're animated
        for (uint256 i; i < 9; i++) {
            // If the last digit == i, it is animated
            if (i == animated % 10) {
                buf[i] = setForegroundAnimation(a, i, multiplier);
                multiplier += 1; // Increment the multiplier
                animated = animated / 10; // Move to next digit
            }
        }

        // Plague tokens have background animations
        if (a.activation == Activation.Plague) {
            buf[9] = setBackgroundAnimation(a);
        }

        // Generate CSS keyframes
        string memory keyframes = setKeyframes(
            a.activation,
            colors,
            a.altColors
        );

        return
            string(
                abi.encodePacked(
                    buf[0],
                    buf[1],
                    buf[2],
                    buf[3],
                    buf[4],
                    buf[5],
                    buf[6],
                    buf[7],
                    buf[8],
                    buf[9],
                    keyframes
                )
            );
    }

    /// @notice Styles a CSS class for a background with animation
    /// @param a the animation parameters
    /// @return a string representing the SVG's background animation style
    function setBackgroundAnimation(
        AnimParams memory a
    ) public pure returns (string memory) {
        return
            string(
                abi.encodePacked(
                    ".r{animation: z ",
                    a.bgDuration.toString(),
                    "ms ",
                    a.bgDelay.toString(),
                    a.easing,
                    " infinite;}"
                )
            );
    }

    /// @notice Styles a CSS class with animation
    /// @param a the animation parameters
    /// @param class  index of the character being styled in the char/color arrs
    /// @param multiplier the multiplier for delay and duration increments
    /// @return A string representing a style on a class selector
    function setForegroundAnimation(
        AnimParams memory a,
        uint256 class,
        uint256 multiplier
    ) public view returns (string memory) {
        return
            string(
                abi.encodePacked(
                    ".",
                    classes[class],
                    "{animation:x ",
                    (a.duration + a.durationInc * multiplier).toString(),
                    "ms ",
                    (a.delay + a.delayInc * multiplier).toString(),
                    a.easing,
                    " infinite;}"
                )
            );
    }

    /// @notice Styles a CSS class without animation
    /// @param class the class selector to use
    /// @param color the color to use
    /// @return A string representing a style on a class selector
    function setCSSColor(
        string memory class,
        string memory color
    ) public pure returns (string memory) {
        return string(abi.encodePacked(".", class, "{color:", color, ";}"));
    }

    /// @notice Generates CSS animation keyframes
    /// @param activation the token's activation
    /// @param colors the color scheme of the token's zone
    /// @param altColors alt colors of a Plague token
    /// @return a string representing the token's CSS keyframes
    function setKeyframes(
        Activation activation,
        string[10] memory colors,
        string[2] memory altColors
    ) public pure returns (string memory) {
        // Plague tokens' backgrounds alternate between two colors
        if (activation == Activation.Plague) {
            return
                string(
                    abi.encodePacked(
                        "@keyframes x{0%{color:",
                        altColors[0],
                        ";}50%{color:",
                        altColors[1],
                        "}}@keyframes z{0%{background-color:",
                        altColors[0],
                        ";}50%{background-color:",
                        altColors[1],
                        "}}"
                    )
                );
        } else {
            // Foreground animations cycle through colors
            string[11] memory buf;
            buf[0] = "@keyframes x{";
            for (uint256 i; i < 10; i++) {
                buf[i + 1] = string(
                    abi.encodePacked(
                        (i * 10).toString(),
                        "%{color:",
                        colors[i % 10],
                        ";}"
                    )
                );
            }

            return
                string(
                    abi.encodePacked(
                        buf[0],
                        buf[1],
                        buf[2],
                        buf[3],
                        buf[4],
                        buf[5],
                        buf[6],
                        buf[7],
                        buf[8],
                        buf[9],
                        buf[10],
                        "}"
                    )
                );
        }
    }

    /// @notice generates Javascript for inclusion in animated tokens
    /// @param p is a SVGParams struct passed from TerraformsData
    /// @param a is an AnimParams struct passed from TerraformsData
    /// @return a string representing the token's JavaScript
    function generateScript(
        AnimParams memory a,
        SVGParams memory p
    ) public pure returns (string memory) {
        string memory biomeCode = string(
            abi.encodePacked(
                "['",
                p.chars[0],
                "','",
                p.chars[1],
                "','",
                p.chars[2],
                "','",
                p.chars[3],
                "','",
                p.chars[4],
                "','",
                p.chars[5],
                "','",
                p.chars[6],
                "','",
                p.chars[7],
                "','",
                p.chars[8],
                "']"
            )
        );

        string memory chroma;
        if (a.activation == Activation.Plague) {
            chroma = "Plague";
        } else if (a.duration == 300) {
            chroma = "Hyper";
        } else if (a.duration == 800) {
            chroma = "Pulse";
        } else {
            chroma = "Flow";
        }

        return
            string(
                abi.encodePacked(
                    "<script>let MODE=",
                    p.status.toString(),
                    ";let BIOMECODE=",
                    biomeCode,
                    ";let BIOME=",
                    p.biome.toString(),
                    ";let ZONE='",
                    p.zoneName,
                    "';let CHROMA='",
                    chroma,
                    "';let ANTENNA=",
                    uint256(p.antenna).toString(),
                    ";let ATTUNEMENT=",
                    p.attunement.toString(),
                    ";let RESOURCE=",
                    p.resourceLvl.toString(),
                    ";let DIRECTION=",
                    p.resourceDirection.toString(),
                    ";const SEED=",
                    (uint256(keccak256(abi.encodePacked(p.level, p.tile))) %
                        10_000).toString(),
                    ";",
                    p.script,
                    "</script>"
                )
            );
    }

    /* * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * *
     * PUBLIC: ADMINISTRATIVE
     * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * * */
    /// @notice Locks the contract
    function lock() public onlyOwner notLocked {
        isLocked = true;
    }
}
