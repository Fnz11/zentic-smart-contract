// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Roles} from "./Roles.sol";
import {ITicketNFT} from "./ITicketNFT.sol";

contract TicketNFT is ERC721, ERC721URIStorage, AccessControl, ITicketNFT {
    error TokenDoesNotExist(uint256 tokenId);
    error TokenAlreadyRedeemed(uint256 tokenId);
    error CannotBurnRedeemedTicket(uint256 tokenId);

    uint256 private _nextTokenId = 1;

    struct TicketInfo {
        uint256 eventId;
        uint256 categoryId;
        uint256 mintTimestamp;
        bool redeemed;
    }

    mapping(uint256 => TicketInfo) private _tickets;

    constructor() ERC721("ZenTic Ticket", "ZTK") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(Roles.MINTER_ROLE, msg.sender);
        _grantRole(Roles.REDEEMER_ROLE, msg.sender);
        _grantRole(Roles.BURNER_ROLE, msg.sender);
    }

    function mintTicket(address to, uint256 eventId, uint256 categoryId, string memory metadataURI) external onlyRole(Roles.MINTER_ROLE) returns (uint256) {
        uint256 tokenId = _nextTokenId++;
        _tickets[tokenId] = TicketInfo({
            eventId: eventId,
            categoryId: categoryId,
            mintTimestamp: block.timestamp,
            redeemed: false
        });
        _setTokenURI(tokenId, metadataURI);
        _safeMint(to, tokenId);
        emit TicketMinted(tokenId, eventId, categoryId, to, block.timestamp);
        return tokenId;
    }

    function redeemTicket(uint256 tokenId) external onlyRole(Roles.REDEEMER_ROLE) {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);
        if (_tickets[tokenId].redeemed) revert TokenAlreadyRedeemed(tokenId);
        _tickets[tokenId].redeemed = true;
        emit TicketRedeemed(tokenId, block.timestamp);
    }

    function burnTicket(uint256 tokenId) external onlyRole(Roles.BURNER_ROLE) {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);
        if (_tickets[tokenId].redeemed) revert CannotBurnRedeemedTicket(tokenId);
        delete _tickets[tokenId];
        _burn(tokenId);
        emit TicketBurned(tokenId, block.timestamp);
    }

    function forceBurnTicket(uint256 tokenId) external onlyRole(Roles.BURNER_ROLE) {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);
        delete _tickets[tokenId];
        _burn(tokenId);
        emit TicketBurned(tokenId, block.timestamp);
    }

    function isRedeemed(uint256 tokenId) external view returns (bool) {
        if (_ownerOf(tokenId) == address(0)) revert TokenDoesNotExist(tokenId);
        return _tickets[tokenId].redeemed;
    }

    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage, AccessControl) returns (bool) {
        return interfaceId == type(ITicketNFT).interfaceId || super.supportsInterface(interfaceId);
    }
}
