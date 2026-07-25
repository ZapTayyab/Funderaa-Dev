// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title ProfitVault
/// @notice Distributes founder-deposited ETH profits to investors pro-rata by stake.
/// @dev Pull-based claims; admin can only register stakes.
contract ProfitVault {
    address public admin;
    bool public paused;

    // roundId => founder address
    mapping(string => address) public roundFounder;

    // roundId => investor => stake
    mapping(string => mapping(address => uint256)) public stakes;
    // roundId => total stake
    mapping(string => uint256) public totalRoundStake;
    // roundId => total profit deposited (ETH in wei)
    mapping(string => uint256) public totalRoundProfit;
    // roundId => investor => claimed amount
    mapping(string => mapping(address => uint256)) public claimed;

    string[] private _roundIds;
    mapping(bytes32 => bool) private _roundKnown;

    event ProfitDeposited(string indexed roundId, uint256 amount, uint256 totalRoundProfit);
    event ProfitClaimed(address indexed investor, uint256 amount);
    event StakeRegistered(string indexed roundId, address indexed investor, uint256 amount);
    event RoundFounderRegistered(string indexed roundId, address indexed founder);
    event Paused(address indexed admin);
    event Unpaused(address indexed admin);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }

    modifier onlyFounderOrAdmin(string memory roundId) {
        address founder = roundFounder[roundId];
        require(msg.sender == admin || (founder != address(0) && msg.sender == founder), "Only founder/admin");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "Paused");
        _;
    }

    constructor() {
        admin = msg.sender;
    }

    function registerRoundFounder(string memory roundId, address founder) external onlyAdmin {
        require(bytes(roundId).length > 0, "Round required");
        require(founder != address(0), "Invalid founder");
        roundFounder[roundId] = founder;
        emit RoundFounderRegistered(roundId, founder);
    }

    function pause() external onlyAdmin {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyAdmin {
        paused = false;
        emit Unpaused(msg.sender);
    }

    function registerStake(
        string memory roundId,
        address investor,
        uint256 amount
    ) external onlyAdmin whenNotPaused {
        require(bytes(roundId).length > 0, "Round required");
        require(investor != address(0), "Invalid investor");
        require(amount > 0, "Amount must be > 0");

        if (!_roundKnown[keccak256(bytes(roundId))]) {
            _roundKnown[keccak256(bytes(roundId))] = true;
            _roundIds.push(roundId);
        }

        stakes[roundId][investor] += amount;
        totalRoundStake[roundId] += amount;

        emit StakeRegistered(roundId, investor, amount);
    }

    function depositProfit(string memory roundId)
        external
        payable
        whenNotPaused
        onlyFounderOrAdmin(roundId)
    {
        require(bytes(roundId).length > 0, "Round required");
        require(msg.value > 0, "No profit sent");

        if (!_roundKnown[keccak256(bytes(roundId))]) {
            _roundKnown[keccak256(bytes(roundId))] = true;
            _roundIds.push(roundId);
        }

        totalRoundProfit[roundId] += msg.value;
        emit ProfitDeposited(roundId, msg.value, totalRoundProfit[roundId]);
    }

    function getClaimableAmount(address investor) public view returns (uint256) {
        if (investor == address(0)) return 0;
        uint256 totalClaimable = 0;
        for (uint256 i = 0; i < _roundIds.length; i++) {
            string memory roundId = _roundIds[i];
            totalClaimable += getRoundClaimableAmount(roundId, investor);
        }
        return totalClaimable;
    }

    function getRoundClaimableAmount(string memory roundId, address investor)
        public
        view
        returns (uint256)
    {
        uint256 roundStake = totalRoundStake[roundId];
        if (roundStake == 0) return 0;
        uint256 investorStake = stakes[roundId][investor];
        if (investorStake == 0) return 0;
        uint256 entitled = (totalRoundProfit[roundId] * investorStake) / roundStake;
        uint256 alreadyClaimed = claimed[roundId][investor];
        if (entitled <= alreadyClaimed) return 0;
        return entitled - alreadyClaimed;
    }

    function getProfitShare(string memory roundId, address investor)
        external
        view
        returns (uint256 entitled, uint256 alreadyClaimed, uint256 claimable)
    {
        uint256 roundStake = totalRoundStake[roundId];
        if (roundStake == 0) return (0, 0, 0);
        uint256 investorStake = stakes[roundId][investor];
        if (investorStake == 0) return (0, 0, 0);
        uint256 totalProfit = totalRoundProfit[roundId];
        entitled = (totalProfit * investorStake) / roundStake;
        alreadyClaimed = claimed[roundId][investor];
        claimable = entitled > alreadyClaimed ? (entitled - alreadyClaimed) : 0;
    }

    function claimProfits() external whenNotPaused {
        uint256 totalClaimable = 0;
        for (uint256 i = 0; i < _roundIds.length; i++) {
            string memory roundId = _roundIds[i];
            uint256 claimable = getRoundClaimableAmount(roundId, msg.sender);
            if (claimable > 0) {
                claimed[roundId][msg.sender] += claimable;
                totalClaimable += claimable;
            }
        }

        require(totalClaimable > 0, "Nothing to claim");

        (bool sent, ) = msg.sender.call{value: totalClaimable}('');
        require(sent, "Transfer failed");

        emit ProfitClaimed(msg.sender, totalClaimable);
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Invalid address");
        admin = newAdmin;
    }
}
