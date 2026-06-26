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
3. Yêu cầu môi trường

Trước khi chạy hệ thống, cần cài đặt:

sudo apt update
sudo apt install -y git curl docker.io docker-compose

Kiểm tra Docker:

docker --version
docker-compose --version

Cấp quyền chạy Docker:

sudo usermod -aG docker $USER

Sau đó đăng xuất và đăng nhập lại, hoặc chạy:

newgrp docker
4. Khởi động mạng Fabric

Di chuyển vào thư mục project:

cd library-network

Cấp quyền chạy cho các file script:

chmod +x *.sh

Khởi động các container:

docker-compose up -d

Kiểm tra container:

docker ps
5. Tạo channel và join peer

Chạy script tạo channel và cho các peer tham gia channel:

./join_all.sh

Kiểm tra thông tin channel:

docker exec -it fabric-tools peer channel list
6. Cài đặt chaincode
docker run -dit \
--name fabric-tools \
--network library-network_fabric_net \
-v $HOME/library-network:/workspace \
-v /var/run/docker.sock:/var/run/docker.sock \
-w /workspace \
hyperledger/fabric-tools:2.5.15 sh

docker exec -it fabric-tools sh
Chạy script cài đặt chaincode:

./install_all.sh

Script này thực hiện các bước:

Đóng gói chaincode
Cài đặt chaincode lên các peer
Approve chaincode cho từng tổ chức
Commit chaincode lên channel
Kiểm tra trạng thái commit
