import mysql.connector
from dotenv import load_dotenv
import os

load_dotenv()

# Test MySQL
try:
    conn = mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME"),
        port=int(os.getenv("DB_PORT"))
    )
    print("✅ MySQL connection successful")
    print(f"   Server version: {conn.get_server_info()}")
    conn.close()
except Exception as e:
    print(f"❌ MySQL connection failed: {e}")

# Test Python libraries
libs = ["pandas", "seaborn", "sqlalchemy", "matplotlib"]
for lib in libs:
    try:
        mod = __import__(lib)
        print(f"✅ {lib} {mod.__version__}")
    except ImportError as e:
        print(f"❌ {lib} not found: {e}")