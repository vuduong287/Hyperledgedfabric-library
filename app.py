from flask import Flask, request, jsonify
import subprocess
from flask_cors import CORS
import json
app = Flask(__name__)
CORS(
    app,
    supports_credentials=True,
    origins=[
        "http://103.163.215.19:4000",
        "http://hcmutelibrary.site",
        "http://www.hcmutelibrary.site"
    ]
)

@app.post("/fabric/borrow")
def borrow():
    data = request.json

    book_id = data["bookId"]
    user_id = data["userId"]
    rent_price = data["rentPrice"]
    title = data["title"]
    publisher = data["publisher"]

    command = f"""
docker exec fabric-tools sh -c '
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode invoke \
-o orderer.example.com:7050 \
--tls \
--cafile /workspace/organizations/ordererOrganizations/example.com/msp/tlscacerts/tlsca.example.com-cert.pem \
-C mychannel \
-n librarycc \
--peerAddresses peer0.library.com:7051 \
--tlsRootCertFiles /workspace/organizations/peerOrganizations/library.com/peers/peer0.library.com/tls/ca.crt \
--peerAddresses peer0.publisher.com:7051 \
--tlsRootCertFiles /workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt \
-c "{{\\"function\\":\\"BorrowBook\\",\\"Args\\":[\\"{book_id}\\",\\"{title}\\",\\"{publisher}\\",\\"{rent_price}\\",\\"{user_id}\\"]}}" \
--waitForEvent
'
"""

    result = subprocess.run(
        command,
        shell=True,
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    return jsonify({
        "success": True,
        "result": result.stdout
    })

@app.get("/fabric/borrow/by-publisher")
def get_borrow_by_publisher():
    publisher = request.args.get("publisher")

    if not publisher:
        return jsonify({
            "success": False,
            "error": "publisher is required"
        }), 400

    cc_payload = {
        "function": "GetBorrowByPublisher",
        "Args": [publisher]
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    print("===== GET BORROW BY PUBLISHER =====")
    print("publisher:", publisher)
    print("STDOUT:", result.stdout)
    print("STDERR:", result.stderr)
    print("RETURN CODE:", result.returncode)

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr,
            "stdout": result.stdout
        }), 500

    try:
        records = json.loads(result.stdout)
    except Exception:
        records = result.stdout

    return jsonify({
        "success": True,
        "publisher": publisher,
        "data": records
    })



@app.get("/fabric/borrow/check-active")
def check_active_borrow():
    book_id = request.args.get("bookId")
    user_id = request.args.get("userId")

    if not book_id or not user_id:
        return jsonify({
            "success": False,
            "error": "bookId and userId are required"
        }), 400

    cc_payload = {
        "function": "HasActiveBorrow",
        "Args": [book_id, user_id]
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    active = result.stdout.strip().lower() == "true"

    return jsonify({
        "success": True,
        "activeBorrow": active
    })

@app.get("/fabric/borrow/all")
def get_all_borrow_records():

    cc_payload = {
        "function": "GetAllBorrowRecords",
        "Args": []
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    print("===== GET ALL BORROW RECORDS =====")
    print("STDOUT:", result.stdout)
    print("STDERR:", result.stderr)

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    try:
        records = json.loads(result.stdout)
    except Exception:
        records = result.stdout

    return jsonify({
        "success": True,
        "count": len(records) if isinstance(records, list) else 0,
        "data": records
    })

@app.get("/fabric/borrow/monthly-revenue")
def get_monthly_revenue():

    publisher = request.args.get("publisher")
    year = request.args.get("year")
    month = request.args.get("month")

    cc_payload = {
        "function": "GetMonthlyRevenueByPublisher",
        "Args": [publisher, year, month]
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    result = subprocess.run(
        ["docker","exec","fabric-tools","sh","-c",invoke_cmd],
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    return jsonify({
        "success": True,
        "data": json.loads(result.stdout)
    })


@app.get("/fabric/borrow/top-books")
def get_top_books():

    publisher = request.args.get("publisher")

    if not publisher:
        return jsonify({
            "success": False,
            "error": "publisher is required"
        }), 400

    cc_payload = {
        "function": "GetTop5BorrowedBooksByPublisher",
        "Args": [publisher]
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    try:
        data = json.loads(result.stdout)
    except Exception:
        data = []

    return jsonify({
        "success": True,
        "publisher": publisher,
        "data": data
    })



@app.get("/fabric/borrow/monthly-records")
def get_monthly_records():

    publisher = request.args.get("publisher")
    year = request.args.get("year")
    month = request.args.get("month")

    if not publisher or not year or not month:
        return jsonify({
            "success": False,
            "error": "publisher, year and month are required"
        }), 400

    cc_payload = {
        "function": "GetBorrowsByPublisherAndMonth",
        "Args": [publisher, str(year), str(month)]
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    try:
        data = json.loads(result.stdout)
    except Exception:
        data = []

    return jsonify({
        "success": True,
        "publisher": publisher,
        "year": year,
        "month": month,
        "count": len(data),
        "data": data
    })

@app.get("/fabric/borrow/top10")
def get_top10_books():

    cc_payload = {
        "function": "GetTop10BorrowedBooks",
        "Args": []
    }

    invoke_cmd = f"""
export CORE_PEER_LOCALMSPID=PublisherMSP
export CORE_PEER_MSPCONFIGPATH=/workspace/organizations/peerOrganizations/publisher.com/users/Admin@publisher.com/msp
export CORE_PEER_ADDRESS=peer0.publisher.com:7051
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_TLS_ROOTCERT_FILE=/workspace/organizations/peerOrganizations/publisher.com/peers/peer0.publisher.com/tls/ca.crt

peer chaincode query \
-C mychannel \
-n librarycc \
-c '{json.dumps(cc_payload)}'
"""

    docker_cmd = [
        "docker",
        "exec",
        "fabric-tools",
        "sh",
        "-c",
        invoke_cmd
    ]

    result = subprocess.run(
        docker_cmd,
        capture_output=True,
        text=True
    )

    print("===== TOP 10 BOOKS =====")
    print("STDOUT:", result.stdout)
    print("STDERR:", result.stderr)

    if result.returncode != 0:
        return jsonify({
            "success": False,
            "error": result.stderr
        }), 500

    try:
        records = json.loads(result.stdout)
    except Exception:
        records = result.stdout

    return jsonify({
        "success": True,
        "count": len(records) if isinstance(records, list) else 0,
        "data": records
    })


@app.get("/health")
def health():
    return {"status": "ok"}


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
