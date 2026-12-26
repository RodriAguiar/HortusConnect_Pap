set -e
cd /certs

# 1. Autoridade certificadora (CA)
openssl genrsa -out ca.key 2048
openssl req -x509 -new -nodes -key ca.key -sha256 -days 3650 -subj "/CN=HortusConnect CA" -out ca.crt

# 2. Certificado do servidor (Mosquitto)
openssl genrsa -out server.key 2048
openssl req -new -key server.key -subj "/CN=broker.hortus.lan" -out server.csr

cat > server.ext <<EOF
subjectAltName = DNS:localhost, DNS:mosquitto, DNS:broker.hortus.lan, IP:127.0.0.1, IP:192.168.1.202
extendedKeyUsage = serverAuth
EOF

openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out server.crt -days 825 -sha256 -extfile server.ext
rm server.csr server.ext
ls -l