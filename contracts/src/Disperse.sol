// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Disperse — Batch ETH & ERC20 transfers in one tx
interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

contract Disperse {
    event DisperseETH(address indexed sender, uint256 total, uint256 count);
    event DisperseToken(address indexed sender, address indexed token, uint256 total, uint256 count);

    /// @notice Send ETH to multiple recipients
    function disperseETH(address[] calldata _to, uint256[] calldata _amounts) external payable {
        require(_to.length > 0, "empty");
        require(_to.length == _amounts.length, "length mismatch");

        uint256 total;
        for (uint256 i; i < _to.length; i++) {
            require(_to[i] != address(0), "zero address");
            require(_amounts[i] > 0, "zero amount");
            (bool ok,) = _to[i].call{value: _amounts[i]}("");
            require(ok, "ETH transfer failed");
            total += _amounts[i];
        }
        require(total == msg.value, "value mismatch");
        emit DisperseETH(msg.sender, total, _to.length);
    }

    /// @notice Send ERC20 tokens to multiple recipients (requires approval)
    function disperseToken(address _token, address[] calldata _to, uint256[] calldata _amounts) external {
        require(_token != address(0), "zero token");
        require(_to.length > 0, "empty");
        require(_to.length == _amounts.length, "length mismatch");

        uint256 total;
        IERC20 token = IERC20(_token);
        for (uint256 i; i < _to.length; i++) {
            require(_to[i] != address(0), "zero address");
            require(_amounts[i] > 0, "zero amount");
            require(token.transferFrom(msg.sender, _to[i], _amounts[i]), "transfer failed");
            total += _amounts[i];
        }
        emit DisperseToken(msg.sender, _token, total, _to.length);
    }

    /// @notice Send equal ETH to all recipients
    function disperseETHEqual(address[] calldata _to, uint256 _amount) external payable {
        require(_to.length > 0, "empty");
        require(_amount > 0, "zero amount");
        require(msg.value == _amount * _to.length, "value mismatch");

        for (uint256 i; i < _to.length; i++) {
            require(_to[i] != address(0), "zero address");
            (bool ok,) = _to[i].call{value: _amount}("");
            require(ok, "ETH transfer failed");
        }
        emit DisperseETH(msg.sender, msg.value, _to.length);
    }

    /// @notice Send equal tokens to all recipients
    function disperseTokenEqual(address _token, address[] calldata _to, uint256 _amount) external {
        require(_token != address(0), "zero token");
        require(_to.length > 0, "empty");
        require(_amount > 0, "zero amount");

        IERC20 token = IERC20(_token);
        for (uint256 i; i < _to.length; i++) {
            require(_to[i] != address(0), "zero address");
            require(token.transferFrom(msg.sender, _to[i], _amount), "transfer failed");
        }
        emit DisperseToken(msg.sender, _token, _amount * _to.length, _to.length);
    }
}
