import subprocess

keytool_path = r"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
keystore_path = r"C:\Users\asus\.android\debug.keystore"

cmd = [keytool_path, "-list", "-v", "-keystore", keystore_path, "-alias", "androiddebugkey", "-storepass", "android", "-keypass", "android"]

try:
    result = subprocess.run(cmd, capture_output=True, text=True)
    with open("sha1.txt", "w", encoding="utf-8") as f:
        for line in result.stdout.splitlines():
            if "SHA1:" in line:
                f.write(line.strip())
                print("Wrote to sha1.txt")
except Exception as e:
    print("Error:", e)
