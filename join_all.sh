#!/bin/bash

echo "================================="
echo " CREATE CHANNEL + JOIN PEERS"
echo "================================="

echo ""
echo "[1/4] Create Channel + Join peer0.library.com"

docker exec peer0.library.com sh -c '
export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/adminmsp
export CORE_PEER_ADDRESS=peer0.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt

peer channel create \
  -o orderer.example.com:7050 \
  -c mychannel \
  -f /channel-artifacts/channel.tx \
  --outputBlock /channel-artifacts/mychannel.block \
  --tls \
  --cafile /orderer-tlsca/tlsca.example.com-cert.pem

peer channel join -b /channel-artifacts/mychannel.block
'

echo ""
echo "[2/4] Join peer1.library.com"

docker exec peer1.library.com sh -c '
export CORE_PEER_LOCALMSPID=LibraryMSP
export CORE_PEER_MSPCONFIGPATH=/adminmsp
export CORE_PEER_ADDRESS=peer1.library.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt

peer channel join -b /channel-artifacts/mychannel.block
'

echo ""
echo "[3/4] Join peer0.publisher.com"

docker exec peer0.publisher.com sh -c '
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/adminmsp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt

peer channel join -b /channel-artifacts/mychannel.block
'

echo ""
echo "[4/4] Join peer1.publisher.com"

docker exec peer1.publisher.com sh -c '
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/adminmsp
export CORE_PEER_ADDRESS=peer1.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/etc/hyperledger/fabric/tls/ca.crt

peer channel join -b /channel-artifacts/mychannel.block
'

echo ""
echo "================================="
echo " CHANNEL CREATED & ALL PEERS JOINED"
echo "================================="
