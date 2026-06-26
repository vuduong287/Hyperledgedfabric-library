#!/bin/bash

set -e

export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/fabric-ca-client

createOrderer() {

  echo "=== Enroll CA Admin Orderer ==="

  mkdir -p organizations/ordererOrganizations/example.com

  export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/fabric-ca-client/orderer

  fabric-ca-client enroll \
    -u http://admin:adminpw@localhost:9054

  CA_CERT=$(basename ${FABRIC_CA_CLIENT_HOME}/msp/cacerts/*)

  cat > ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml << EOF
NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: orderer
EOF

  fabric-ca-client register \
    --id.name orderer \
    --id.secret ordererpw \
    --id.type orderer

  fabric-ca-client register \
    --id.name ordererAdmin \
    --id.secret ordererAdminpw \
    --id.type admin

  fabric-ca-client enroll \
    -u http://orderer:ordererpw@localhost:9054 \
    -M ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp

  cp ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml \
     ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/config.yaml

  fabric-ca-client enroll \
    -u http://orderer:ordererpw@localhost:9054 \
    --enrollment.profile tls \
    --csr.hosts orderer.example.com \
    --csr.hosts localhost \
    -M ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls

  cp ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/tlscacerts/* \
     ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/ca.crt

  cp ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/signcerts/* \
     ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/server.crt

  cp ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/keystore/* \
     ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/server.key

  mkdir -p ${PWD}/organizations/ordererOrganizations/example.com/msp/tlscacerts

  cp ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/tls/tlscacerts/* \
     ${PWD}/organizations/ordererOrganizations/example.com/msp/tlscacerts/tlsca.example.com-cert.pem

  mkdir -p ${PWD}/organizations/ordererOrganizations/example.com/msp

  cp -r \
    ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/cacerts \
    ${PWD}/organizations/ordererOrganizations/example.com/msp/

  cp \
    ${PWD}/organizations/ordererOrganizations/example.com/orderers/orderer.example.com/msp/config.yaml \
    ${PWD}/organizations/ordererOrganizations/example.com/msp/
}

createPeerOrg() {

  ORG=$1
  PORT=$2

  echo "=== Create $ORG ==="

  mkdir -p organizations/peerOrganizations/${ORG}.com

  export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/fabric-ca-client/${ORG}

  fabric-ca-client enroll \
    -u http://admin:adminpw@localhost:${PORT}

  CA_CERT=$(basename ${FABRIC_CA_CLIENT_HOME}/msp/cacerts/*)

  cat > ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml << EOF
NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/${CA_CERT}
    OrganizationalUnitIdentifier: orderer
EOF

  fabric-ca-client register \
    --id.name peer0 \
    --id.secret peer0pw \
    --id.type peer

  fabric-ca-client register \
    --id.name peer1 \
    --id.secret peer1pw \
    --id.type peer

  fabric-ca-client register \
    --id.name orgadmin \
    --id.secret orgadminpw \
    --id.type admin

  fabric-ca-client enroll \
    -u http://peer0:peer0pw@localhost:${PORT} \
    -M ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/msp

  cp ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/msp/config.yaml

  fabric-ca-client enroll \
    -u http://peer1:peer1pw@localhost:${PORT} \
    -M ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/msp

  cp ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/msp/config.yaml

  fabric-ca-client enroll \
    -u http://orgadmin:orgadminpw@localhost:${PORT} \
    -M ${PWD}/organizations/peerOrganizations/${ORG}.com/users/Admin@${ORG}.com/msp

  cp ${FABRIC_CA_CLIENT_HOME}/msp/config.yaml \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/users/Admin@${ORG}.com/msp/config.yaml

  # PEER0 TLS
  fabric-ca-client enroll \
    -u http://peer0:peer0pw@localhost:${PORT} \
    --csr.hosts peer0.${ORG}.com \
    --csr.hosts localhost \
    --enrollment.profile tls \
    -M ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/tlscacerts/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/ca.crt

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/signcerts/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/server.crt

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/keystore/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/tls/server.key

  # PEER1 TLS
  fabric-ca-client enroll \
    -u http://peer1:peer1pw@localhost:${PORT} \
    --csr.hosts peer1.${ORG}.com \
    --csr.hosts localhost \
    --enrollment.profile tls \
    -M ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/tlscacerts/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/ca.crt

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/signcerts/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/server.crt

  cp ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/keystore/* \
     ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer1.${ORG}.com/tls/server.key

  # ORG MSP
  mkdir -p ${PWD}/organizations/peerOrganizations/${ORG}.com/msp

  cp -r \
    ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/msp/cacerts \
    ${PWD}/organizations/peerOrganizations/${ORG}.com/msp/

  cp \
    ${PWD}/organizations/peerOrganizations/${ORG}.com/peers/peer0.${ORG}.com/msp/config.yaml \
    ${PWD}/organizations/peerOrganizations/${ORG}.com/msp/
}

createOrderer
createPeerOrg library 7054
createPeerOrg publisher 8054

echo "DONE"
