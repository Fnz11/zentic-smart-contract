// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface ITicketNFT {
    event TicketMinted(uint256 indexed tokenId, uint256 indexed eventId, uint256 indexed categoryId, address buyer, uint256 timestamp);
    event TicketRedeemed(uint256 indexed tokenId, uint256 timestamp);
    event TicketBurned(uint256 indexed tokenId, uint256 timestamp);

    function mintTicket(address to, uint256 eventId, uint256 categoryId, string memory metadataURI) external returns (uint256);
    function redeemTicket(uint256 tokenId) external;
    function burnTicket(uint256 tokenId) external;
    function isRedeemed(uint256 tokenId) external view returns (bool);
}
