// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Disperse.sol";

contract MockToken {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    function mint(address to, uint256 a) external { balanceOf[to] += a; }
    function approve(address s, uint256 a) external returns (bool) { allowance[msg.sender][s] = a; return true; }
    function transferFrom(address f, address t, uint256 a) external returns (bool) {
        require(balanceOf[f] >= a && allowance[f][msg.sender] >= a);
        allowance[f][msg.sender] -= a; balanceOf[f] -= a; balanceOf[t] += a; return true;
    }
}

contract DisperseTest is Test {
    Disperse d;
    MockToken token;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address charlie = makeAddr("charlie");

    function setUp() public {
        d = new Disperse();
        token = new MockToken();
        token.mint(address(this), 100_000e18);
        token.approve(address(d), type(uint256).max);
    }

    // ─── Disperse ETH ────────────────────────────────────────────────
    function test_disperseETH() public {
        address[] memory to = new address[](2);
        uint256[] memory amounts = new uint256[](2);
        to[0] = alice; to[1] = bob;
        amounts[0] = 1 ether; amounts[1] = 2 ether;

        d.disperseETH{value: 3 ether}(to, amounts);
        assertEq(alice.balance, 1 ether);
        assertEq(bob.balance, 2 ether);
    }

    function test_disperseETH_empty() public {
        address[] memory to = new address[](0);
        uint256[] memory amounts = new uint256[](0);
        vm.expectRevert(bytes("empty"));
        d.disperseETH(to, amounts);
    }

    function test_disperseETH_mismatch() public {
        address[] memory to = new address[](1);
        uint256[] memory amounts = new uint256[](2);
        to[0] = alice;
        amounts[0] = 1; amounts[1] = 2;
        vm.expectRevert(bytes("length mismatch"));
        d.disperseETH{value: 3}(to, amounts);
    }

    function test_disperseETH_zeroAddr() public {
        address[] memory to = new address[](1);
        uint256[] memory amounts = new uint256[](1);
        to[0] = address(0); amounts[0] = 1 ether;
        vm.expectRevert(bytes("zero address"));
        d.disperseETH{value: 1 ether}(to, amounts);
    }

    function test_disperseETH_zeroAmount() public {
        address[] memory to = new address[](1);
        uint256[] memory amounts = new uint256[](1);
        to[0] = alice; amounts[0] = 0;
        vm.expectRevert(bytes("zero amount"));
        d.disperseETH(to, amounts);
    }

    function test_disperseETH_valueMismatch() public {
        address[] memory to = new address[](1);
        uint256[] memory amounts = new uint256[](1);
        to[0] = alice; amounts[0] = 1 ether;
        vm.expectRevert(bytes("value mismatch"));
        d.disperseETH{value: 2 ether}(to, amounts);
    }

    // ─── Disperse Token ──────────────────────────────────────────────
    function test_disperseToken() public {
        address[] memory to = new address[](3);
        uint256[] memory amounts = new uint256[](3);
        to[0] = alice; to[1] = bob; to[2] = charlie;
        amounts[0] = 100e18; amounts[1] = 200e18; amounts[2] = 300e18;

        d.disperseToken(address(token), to, amounts);
        assertEq(token.balanceOf(alice), 100e18);
        assertEq(token.balanceOf(bob), 200e18);
        assertEq(token.balanceOf(charlie), 300e18);
    }

    function test_disperseToken_zeroToken() public {
        address[] memory to = new address[](1);
        uint256[] memory amounts = new uint256[](1);
        to[0] = alice; amounts[0] = 100;
        vm.expectRevert(bytes("zero token"));
        d.disperseToken(address(0), to, amounts);
    }

    function test_disperseToken_empty() public {
        address[] memory to = new address[](0);
        uint256[] memory amounts = new uint256[](0);
        vm.expectRevert(bytes("empty"));
        d.disperseToken(address(token), to, amounts);
    }

    // ─── Equal ETH ───────────────────────────────────────────────────
    function test_disperseETHEqual() public {
        address[] memory to = new address[](3);
        to[0] = alice; to[1] = bob; to[2] = charlie;

        d.disperseETHEqual{value: 3 ether}(to, 1 ether);
        assertEq(alice.balance, 1 ether);
        assertEq(bob.balance, 1 ether);
        assertEq(charlie.balance, 1 ether);
    }

    function test_disperseETHEqual_empty() public {
        address[] memory to = new address[](0);
        vm.expectRevert(bytes("empty"));
        d.disperseETHEqual(to, 1 ether);
    }

    function test_disperseETHEqual_zeroAmount() public {
        address[] memory to = new address[](1);
        to[0] = alice;
        vm.expectRevert(bytes("zero amount"));
        d.disperseETHEqual(to, 0);
    }

    function test_disperseETHEqual_valueMismatch() public {
        address[] memory to = new address[](2);
        to[0] = alice; to[1] = bob;
        vm.expectRevert(bytes("value mismatch"));
        d.disperseETHEqual{value: 1 ether}(to, 1 ether);
    }

    // ─── Equal Token ─────────────────────────────────────────────────
    function test_disperseTokenEqual() public {
        address[] memory to = new address[](2);
        to[0] = alice; to[1] = bob;

        d.disperseTokenEqual(address(token), to, 500e18);
        assertEq(token.balanceOf(alice), 500e18);
        assertEq(token.balanceOf(bob), 500e18);
    }

    function test_disperseTokenEqual_zeroToken() public {
        address[] memory to = new address[](1);
        to[0] = alice;
        vm.expectRevert(bytes("zero token"));
        d.disperseTokenEqual(address(0), to, 100);
    }

    function test_disperseTokenEqual_empty() public {
        address[] memory to = new address[](0);
        vm.expectRevert(bytes("empty"));
        d.disperseTokenEqual(address(token), to, 100);
    }

    function test_disperseTokenEqual_zeroAmount() public {
        address[] memory to = new address[](1);
        to[0] = alice;
        vm.expectRevert(bytes("zero amount"));
        d.disperseTokenEqual(address(token), to, 0);
    }
}
