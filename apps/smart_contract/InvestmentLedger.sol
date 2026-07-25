// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract InvestmentLedger {
    struct Investment {
        string investorId;
        string startupId;
        string roundId;
        uint256 amountUsd;
        uint256 timestamp;
        bool exists;
    }

    mapping(string => Investment) private investments;
    mapping(string => uint256) private roundTotals;
    address public admin;
    uint256 public totalInvestments;
    uint256 public totalAmountUsd;

    event InvestmentRecorded(
        string indexed investmentId,
        string investorId,
        string startupId,
        uint256 amountUsd,
        uint256 timestamp
    );

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin can record investments");
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    function recordInvestment(
        string memory investmentId,
        string memory investorId,
        string memory startupId,
        string memory roundId,
        uint256 amountUsd
    ) external onlyAdmin {
        require(!investments[investmentId].exists, "Investment already recorded");
        require(amountUsd > 0, "Amount must be greater than 0");
        require(bytes(investmentId).length > 0, "Investment ID required");

        investments[investmentId] = Investment({
            investorId: investorId,
            startupId: startupId,
            roundId: roundId,
            amountUsd: amountUsd,
            timestamp: block.timestamp,
            exists: true
        });

        totalInvestments++;
        totalAmountUsd += amountUsd;
        roundTotals[roundId] += amountUsd;

        emit InvestmentRecorded(
            investmentId,
            investorId,
            startupId,
            amountUsd,
            block.timestamp
        );
    }

    function getInvestment(string memory investmentId)
        external
        view
        returns (
            string memory investorId,
            string memory startupId,
            string memory roundId,
            uint256 amountUsd,
            uint256 timestamp,
            bool exists
        )
    {
        Investment memory inv = investments[investmentId];
        return (
            inv.investorId,
            inv.startupId,
            inv.roundId,
            inv.amountUsd,
            inv.timestamp,
            inv.exists
        );
    }

    function getPlatformStats()
        external
        view
        returns (uint256 _totalInvestments, uint256 _totalAmountUsd)
    {
        return (totalInvestments, totalAmountUsd);
    }

    function getRoundTotalInvestment(string memory roundId)
        external
        view
        returns (uint256)
    {
        return roundTotals[roundId];
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Invalid address");
        admin = newAdmin;
    }
}