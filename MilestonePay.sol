// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MilestonePay
/// @notice A minimal onchain escrow for freelance milestone payments.
/// @dev Client locks funds for a milestone. Freelancer marks it done.
///      Client approves (releasing funds) or the milestone auto-releases
///      after a deadline if the client goes silent. Built for Monad testnet.
contract MilestonePay {
    enum Status {
        None,
        Funded,
        MarkedComplete,
        Released,
        Refunded
    }

    struct Milestone {
        address client;
        address freelancer;
        uint256 amount;
        uint256 deadline;      // unix timestamp after which auto-release is allowed
        Status status;
        string description;    // short label, e.g. "Meta SDK integration"
    }

    uint256 public milestoneCount;
    mapping(uint256 => Milestone) public milestones;

    // milestoneIds a given address is involved in, for easy frontend lookups
    mapping(address => uint256[]) public clientMilestones;
    mapping(address => uint256[]) public freelancerMilestones;

    event MilestoneCreated(
        uint256 indexed id,
        address indexed client,
        address indexed freelancer,
        uint256 amount,
        uint256 deadline,
        string description
    );
    event MilestoneMarkedComplete(uint256 indexed id);
    event MilestoneReleased(uint256 indexed id, address indexed to, uint256 amount);
    event MilestoneRefunded(uint256 indexed id, address indexed to, uint256 amount);

    modifier onlyClient(uint256 id) {
        require(msg.sender == milestones[id].client, "MilestonePay: not client");
        _;
    }

    modifier onlyFreelancer(uint256 id) {
        require(msg.sender == milestones[id].freelancer, "MilestonePay: not freelancer");
        _;
    }

    modifier exists(uint256 id) {
        require(milestones[id].status != Status.None, "MilestonePay: unknown milestone");
        _;
    }

    /// @notice Client creates and funds a milestone in one transaction.
    /// @param freelancer Address that will receive payment on approval.
    /// @param deadlineInDays Days from now after which auto-release becomes possible.
    /// @param description Short human-readable label for the milestone.
    function createMilestone(
        address freelancer,
        uint256 deadlineInDays,
        string calldata description
    ) external payable returns (uint256 id) {
        require(msg.value > 0, "MilestonePay: no funds sent");
        require(freelancer != address(0), "MilestonePay: bad freelancer address");
        require(freelancer != msg.sender, "MilestonePay: client and freelancer must differ");

        id = milestoneCount++;

        milestones[id] = Milestone({
            client: msg.sender,
            freelancer: freelancer,
            amount: msg.value,
            deadline: block.timestamp + (deadlineInDays * 1 days),
            status: Status.Funded,
            description: description
        });

        clientMilestones[msg.sender].push(id);
        freelancerMilestones[freelancer].push(id);

        emit MilestoneCreated(id, msg.sender, freelancer, msg.value, milestones[id].deadline, description);
    }

    /// @notice Freelancer signals the work is done. Does not move funds yet.
    function markComplete(uint256 id) external exists(id) onlyFreelancer(id) {
        Milestone storage m = milestones[id];
        require(m.status == Status.Funded, "MilestonePay: not in funded state");
        m.status = Status.MarkedComplete;
        emit MilestoneMarkedComplete(id);
    }

    /// @notice Client approves completed work, releasing funds to the freelancer.
    function approve(uint256 id) external exists(id) onlyClient(id) {
        Milestone storage m = milestones[id];
        require(m.status == Status.MarkedComplete, "MilestonePay: not marked complete");
        m.status = Status.Released;
        (bool ok, ) = payable(m.freelancer).call{value: m.amount}("");
        require(ok, "MilestonePay: transfer failed");
        emit MilestoneReleased(id, m.freelancer, m.amount);
    }

    /// @notice Anyone can trigger release after the deadline if the freelancer
    ///         marked it complete but the client never responded. Protects the
    ///         freelancer from a client who ghosts after delivery.
    function autoRelease(uint256 id) external exists(id) {
        Milestone storage m = milestones[id];
        require(m.status == Status.MarkedComplete, "MilestonePay: not marked complete");
        require(block.timestamp >= m.deadline, "MilestonePay: deadline not reached");
        m.status = Status.Released;
        (bool ok, ) = payable(m.freelancer).call{value: m.amount}("");
        require(ok, "MilestonePay: transfer failed");
        emit MilestoneReleased(id, m.freelancer, m.amount);
    }

    /// @notice Client can reclaim funds if the freelancer never marked the
    ///         milestone complete before the deadline passed.
    function refund(uint256 id) external exists(id) onlyClient(id) {
        Milestone storage m = milestones[id];
        require(m.status == Status.Funded, "MilestonePay: work already in progress or done");
        require(block.timestamp >= m.deadline, "MilestonePay: deadline not reached");
        m.status = Status.Refunded;
        (bool ok, ) = payable(m.client).call{value: m.amount}("");
        require(ok, "MilestonePay: transfer failed");
        emit MilestoneRefunded(id, m.client, m.amount);
    }

    function getClientMilestones(address client) external view returns (uint256[] memory) {
        return clientMilestones[client];
    }

    function getFreelancerMilestones(address freelancer) external view returns (uint256[] memory) {
        return freelancerMilestones[freelancer];
    }
}
