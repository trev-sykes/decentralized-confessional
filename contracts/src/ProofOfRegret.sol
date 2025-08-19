// SPDX-License-Identifier: MIT
pragma solidity ^0.8.27;

/// @title ProofOfRegret - A contract for confessing regrets and seeking forgiveness
/// @notice This contract allows users to confess regrets with 0.001 ETH, seek forgiveness from others for 0.0001 ETH each, and resolve confessions after 3 days based on a forgiveness threshold.
/// @dev Confessions are stored with a deadline, and ETH is distributed based on forgiveness outcomes.
contract ProofOfRegret {
    error ContractIsCurrentlyPaused();
    error ConfessionMustBeUnder280Characters();
    error ConfessionAlreadyResolved();
    error ConfessionPeriodEnded();
    error DeadlineNotReached();
    error YouAlreadyForgave();
    error MustSendExactly0_001EthToConfess();
    error MustSendExactly0_0001EthToForgive();
    error NeedsMoreThanZero();
    error OnlyTreasuryCanCall();
    error TransferFailed();
    error PayoutFailed();
    error RedemptionAlreadyMet();
    error InvalidConfessionId();
    error InsufficientFunds();

    struct Confession {
        address confessor; // The address of the user who confessed
        string confession; // The confession text (max 280 characters)
        uint256 amount; // Initial 0.001 ETH deposit
        uint256 deadline; // Time when confession can be resolved
        bool resolved; // Whether the confession has been resolved
        bool forgiven; // Whether the confession met the forgiveness threshold
        address[] forgivers; // List of addresses who forgave
    }

    uint256 public constant CONFESSION_COST = 0.001 ether; // Cost to confess
    uint256 public constant CONFESSION_CHARACTER_LIMIT = 280; // Max length of confession(X-style)
    uint256 public constant FORGIVENESS_FEE = 0.0001 ether; // Fee to forgive
    uint256 public constant FORGIVENESS_THRESHOLD = 12; // Max number of forgivers
    uint256 public constant TIME_LIMIT = 3 days; // Duration before resolution

    mapping(uint256 => Confession) public confessions; // Mapping of confession ID to Confession struct
    mapping(address user => mapping(uint256 id => bool)) forgiversMap; // track forgiveness
    address public immutable treasury; // Treasury address
    uint256 public treasuryBalance; // Tracks treasury balance
    uint256 public confessionCount; // Total number of confessions
    bool public isPaused; // Pausing mechanism
    bool private isLocked; // Reentrancy Guard

    event NewConfession(uint256 id, string confession, uint256 deadline);
    event ForgivenessGiven(uint256 id, address forgiver, uint256 amount);
    event ConfessionResolved(uint256 id, bool forgiven);
    event ForgiverPayout(uint256 id, address forgiver, uint256 amount);
    event TreasuryFundsWithdrew(uint256 time, uint256 amount);
    event ConfessionalStateChanged(bool isPaused);
    event DonationReceived();

    modifier checkContractState() {
        if (isPaused) revert ContractIsCurrentlyPaused();
        _;
    }

    modifier onlyTreasuryCanCall() {
        require(msg.sender == treasury, OnlyTreasuryCanCall());
        _;
    }

    modifier nonReentrant() {
        require(!isLocked);
        isLocked = true;
        _;
        isLocked = false;
    }

    modifier onlyValidConfessionId(uint256 id) {
        require(id > 0 && id <= confessionCount, InvalidConfessionId());

        _;
    }

    modifier needsMoreThanZero(uint256 amount) {
        require(amount > 0, NeedsMoreThanZero());
        _;
    }

    constructor() {
        treasury = msg.sender;
    }
    /// @notice Allows a user to submit a confession with a 0.001 ETH deposit
    /// @dev Confession must be under 280 characters and cost exactly 0.001 ETH
    /// @param _confession The text of the confession

    function confess(string memory _confession) public payable checkContractState nonReentrant {
        require(bytes(_confession).length <= CONFESSION_CHARACTER_LIMIT, ConfessionMustBeUnder280Characters());
        require(msg.value == CONFESSION_COST, MustSendExactly0_001EthToConfess());

        confessionCount++;
        Confession storage c = confessions[confessionCount];
        c.confessor = msg.sender;
        c.confession = _confession;
        c.amount = msg.value;
        c.deadline = block.timestamp + TIME_LIMIT;
        emit NewConfession(confessionCount, _confession, c.deadline);
    }

    /// @notice Allows a user to forgive a confession by contributing 0.001 ETH
    /// @dev Requires confession to be unresolved, within deadline, and sender not be the confessor
    /// @param _id The ID of the confession to forgive
    function forgive(uint256 _id) public payable onlyValidConfessionId(_id) checkContractState nonReentrant {
        require(msg.value == FORGIVENESS_FEE, MustSendExactly0_0001EthToForgive());
        require(!hasUserForgiven(_id, msg.sender), YouAlreadyForgave()); // Ensure user has not forgiven

        Confession storage c = confessions[_id]; // ✅ Reference storage, not memory

        require(!c.resolved, ConfessionAlreadyResolved()); // Can only forgive unresolved
        require(block.timestamp <= c.deadline, ConfessionPeriodEnded()); // 3 day limit
        require(msg.sender != c.confessor); // Prevent self-forgiving
        require(c.forgivers.length < FORGIVENESS_THRESHOLD, RedemptionAlreadyMet());

        c.forgivers.push(msg.sender); // ✅ Update storage directly
        forgiversMap[msg.sender][_id] = true;
        emit ForgivenessGiven(_id, msg.sender, msg.value);
    }

    /// @notice Resolves a confession either at it's deadline or at forgiveness_threshold, distributing ETH based on forgiveness
    /// @dev If forgiven (0.0012 ETH), confessor gets deposit + 10% bonus; otherwise, forgivers split deposit
    /// @param _id The ID of the confession to resolve
    function resolve(uint256 _id) public nonReentrant checkContractState {
        Confession storage c = confessions[_id];
        require(!c.resolved, ConfessionAlreadyResolved());
        if (block.timestamp <= c.deadline) revert DeadlineNotReached();
        c.resolved = true;
        uint256 numberOfForgivers = c.forgivers.length;

        uint256 forgiveness = numberOfForgivers * FORGIVENESS_FEE;
        if (numberOfForgivers == FORGIVENESS_THRESHOLD) {
            // Forgiven: Return deposit + 10% of forgiveness
            c.forgiven = true;
            uint256 bonus = forgiveness / 10;
            uint256 totalReturn = c.amount + bonus;
            (bool sent,) = payable(c.confessor).call{value: totalReturn}("");
            require(sent, PayoutFailed());
        } else if (forgiveness > 0) {
            // Unforgiven but voted on: Distribute deposit to forgivers
            uint256 forgiversCut = forgiveness / c.forgivers.length;
            for (uint256 i = 0; i < c.forgivers.length; i++) {
                address forgiver = c.forgivers[i];
                payable(forgiver).transfer(forgiversCut);
                emit ForgiverPayout(_id, forgiver, forgiversCut);
            }
        } else {
            // Unforgiven with no votes: confession amount split between confessor and treasury
            uint256 returnedAmount = c.amount / 2;
            payable(c.confessor).transfer(returnedAmount);
            treasuryBalance += returnedAmount;
        }

        emit ConfessionResolved(_id, c.forgiven);
    }

    /// @notice Retrieves details of a confession
    /// @param _id The ID of the confession to query
    /// @return confessor the one who confessed
    /// @return confession The text of the confession
    /// @return amount The initial deposit (0.001 ETH)
    /// @return forgiveness Total forgiveness ETH received
    /// @return deadline Time when confession can be resolved
    /// @return resolved Whether the confession is resolved
    /// @return forgiven Whether the confession was forgiven
    /// @return forgivers List of addresses who forgave
    function getConfession(uint256 _id)
        public
        view
        returns (
            address confessor,
            string memory confession,
            uint256 amount,
            uint256 forgiveness,
            uint256 deadline,
            bool resolved,
            bool forgiven,
            address[] memory forgivers
        )
    {
        Confession storage c = confessions[_id];
        forgiveness = c.forgivers.length * FORGIVENESS_FEE;
        return (c.confessor, c.confession, c.amount, forgiveness, c.deadline, c.resolved, c.forgiven, c.forgivers);
    }

    function flipConfessionState() public onlyTreasuryCanCall {
        isPaused = !isPaused;
        emit ConfessionalStateChanged(isPaused);
    }

    function withdrawTreasuryFunds() external onlyTreasuryCanCall nonReentrant needsMoreThanZero(treasuryBalance) {
        require(address(this).balance >= treasuryBalance, InsufficientFunds());
        uint256 balance = treasuryBalance;
        treasuryBalance = 0;
        (bool success,) = treasury.call{value: balance}("");
        require(success, TransferFailed());
        emit TreasuryFundsWithdrew(block.timestamp, balance);
    }

    function hasUserForgiven(uint256 id, address user) public view returns (bool) {
        return forgiversMap[user][id];
    }

    function donateToTreasury() external payable needsMoreThanZero(msg.value) {
        treasuryBalance += msg.value;
        emit DonationReceived();
    }

    fallback() external {}

    receive() external payable {}
}
