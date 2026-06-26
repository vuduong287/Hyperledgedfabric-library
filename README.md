# Hyperledger Fabric Library Network

Đây là hệ thống mạng blockchain sử dụng **Hyperledger Fabric** cho bài toán thư viện số.  
Hệ thống dùng blockchain để ghi nhận các giao dịch mượn sách, bao gồm thông tin sách, nhà xuất bản, giá thuê và người dùng.

## 1. Công nghệ sử dụng

- Ubuntu 22.04 LTS
- Docker
- Docker Compose
- Hyperledger Fabric 2.5
- Go Chaincode
- Shell Script
- Git

## 2. Cấu trúc thư mục

```bash
library-network/
├── chaincode/
│   └── librarycc/
│       └── librarycc.go
├── organizations/
├── channel-artifacts/
├── system-genesis-block/
├── docker-compose.yaml
├── configtx.yaml
├── crypto-config.yaml
├── join_all.sh
├── install_all.sh
└── README.md# Hyperledgedfabric-library
