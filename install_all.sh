
#!/bin/bash

set -e

CHANNEL_NAME="mychannel"
CC_NAME="librarycc"
CC_VERSION="2.0"
CC_SEQUENCE="2"

CC_PACKAGE="/workspace/librarycc.tar.gz"
ORDERER_CA="/workspace/organizations/ordererOrganizations/example.com/msp/tlscacerts/tlsca.example.com-cert.pem"
echo "================================="
echo " INSTALL CHAINCODE - LIBRARY"
echo "================================="

export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/library.com/users/Admin@library.com/msp
export CORE_PEER_ADDRESS=peer0.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/library.com/peers/peer0.library.com/tls/ca.crt

peer lifecycle chaincode install $CC_PACKAGE || true

export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/library.com/users/Admin@library.com/msp
export CORE_PEER_ADDRESS=peer1.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/library.com/peers/peer1.library.com/tls/ca.crt

peer lifecycle chaincode install $CC_PACKAGE || true

echo ""
echo "================================="
echo " INSTALL CHAINCODE - PUBLISHER"
echo "================================="

export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer lifecycle chaincode install $CC_PACKAGE || true

export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer1.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer1.publisher.com/tls/ca.crt

peer lifecycle chaincode install $CC_PACKAGE || true

echo ""
echo "================================="
echo " QUERY INSTALLED"
echo "================================="

peer lifecycle chaincode queryinstalled

echo ""
echo "================================="
echo " COPY PACKAGE ID"
echo "================================="
echo "Lay PACKAGE_ID tu ket qua tren roi gan vao bien PACKAGE_ID"
echo ""

read -p "PACKAGE_ID = " PACKAGE_ID

echo ""
echo "================================="
echo " APPROVE - LIBRARY"
echo "================================="

export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/library.com/users/Admin@library.com/msp
export CORE_PEER_ADDRESS=peer0.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/library.com/peers/peer0.library.com/tls/ca.crt

peer lifecycle chaincode approveformyorg \
  -o orderer.example.com:7050 \
  --channelID $CHANNEL_NAME \
  --name $CC_NAME \
  --version $CC_VERSION \
  --package-id $PACKAGE_ID \
  --sequence $CC_SEQUENCE \
  --tls \
  --cafile $ORDERER_CA

echo ""
echo "================================="
echo " APPROVE - PUBLISHER"
echo "================================="

export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer lifecycle chaincode approveformyorg \
  -o orderer.example.com:7050 \
  --channelID $CHANNEL_NAME \
  --name $CC_NAME \
  --version $CC_VERSION \
  --package-id $PACKAGE_ID \
  --sequence $CC_SEQUENCE \
  --tls \
  --cafile $ORDERER_CA

echo ""
echo "================================="
echo " CHECK COMMIT READINESS"
echo "================================="

peer lifecycle chaincode checkcommitreadiness \
  --channelID $CHANNEL_NAME \
  --name $CC_NAME \
  --version $CC_VERSION \
  --sequence $CC_SEQUENCE \
  --tls \
  --cafile $ORDERER_CA \
  --output json

echo ""
echo "================================="
echo " COMMIT CHAINCODE"
echo "================================="

export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/library.com/users/Admin@library.com/msp
export CORE_PEER_ADDRESS=peer0.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/library.com/peers/peer0.library.com/tls/ca.crt

peer lifecycle chaincode commit \
  -o orderer.example.com:7050 \
  --channelID $CHANNEL_NAME \
  --name $CC_NAME \
  --version $CC_VERSION \
  --sequence $CC_SEQUENCE \
  --tls \
  --cafile $ORDERER_CA \
  --peerAddresses peer0.library.com:7051 \
  --tlsRootCertFiles /workspace/organizations/peerOrganizations/library.com/peers/peer0.library.com/tls/ca.crt \
  --peerAddresses peer0.publisher.com:7051 \
  --tlsRootCertFiles /workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

echo ""
echo "================================="
echo " QUERY COMMITTED"
echo "================================="

peer lifecycle chaincode querycommitted -C $CHANNEL_NAME

echo ""
echo "================================="
echo " DONE"
echo "================================="
