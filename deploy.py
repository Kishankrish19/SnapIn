import os
import subprocess
import requests
import json

# ==========================================
# 👇 USER CONFIGURATION (FILL THESE IN)
# ==========================================

# 1. Your GitHub Personal Access Token (Must have 'repo' permissions)
# Generate here: https://github.com/settings/tokens
GITHUB_TOKEN = "***"

# 2. Your GitHub Username and Repository Name
REPO_OWNER = "kishankrish19"
REPO_NAME = "SnapIn"

# 3. The Tag Version for this Release (Must be unique every time, e.g., v1.0.1, v1.0.2)
TAG_NAME = "v1.0.0"

# 4. Release Name and Description
RELEASE_NAME = "SnapIn Alpha v1.0"
RELEASE_BODY = "First Alpha release of SnapIn. Includes secure vault and p2p messaging."

# ==========================================
# 🚀 AUTOMATION SCRIPT STARTS HERE
# ==========================================

def build_apk():
    print(f"🔨 Building Flutter APK ({TAG_NAME})... this may take a while.")
    try:
        # Run the flutter build command
        subprocess.check_call(["flutter", "build", "apk", "--release"], shell=True)
        print("✅ Build Successful!")
    except subprocess.CalledProcessError:
        print("❌ Build Failed. Check your flutter code.")
        exit(1)

def create_github_release():
    print("☁️ Creating GitHub Release...")
    url = f"https://api.github.com/repos/{REPO_OWNER}/{REPO_NAME}/releases"
    
    headers = {
        "Authorization": f"token {GITHUB_TOKEN}",
        "Accept": "application/vnd.github.v3+json"
    }
    
    data = {
        "tag_name": TAG_NAME,
        "target_commitish": "main", # Or 'master' depending on your branch
        "name": RELEASE_NAME,
        "body": RELEASE_BODY,
        "draft": False,
        "prerelease": False
    }

    response = requests.post(url, headers=headers, data=json.dumps(data))
    
    if response.status_code == 201:
        print("✅ Release Created Successfully!")
        return response.json()
    else:
        print(f"❌ Failed to create release: {response.status_code}")
        print(response.text)
        exit(1)

def upload_asset(upload_url, file_path):
    print("Nj Uploading APK to GitHub...")
    
    file_name = os.path.basename(file_path)
    # The upload URL contains a template {?name,label}, remove it
    clean_url = upload_url.split('{')[0] 
    
    params = {"name": file_name}
    headers = {
        "Authorization": f"token {GITHUB_TOKEN}",
        "Content-Type": "application/vnd.android.package-archive"
    }
    
    with open(file_path, "rb") as f:
        data = f.read()
        
    response = requests.post(clean_url, headers=headers, params=params, data=data)
    
    if response.status_code == 201:
        print("✅ APK Uploaded Successfully!")
        print(f"🎉 Download Link: https://github.com/{REPO_OWNER}/{REPO_NAME}/releases/download/{TAG_NAME}/{file_name}")
    else:
        print(f"❌ Upload Failed: {response.status_code}")
        print(response.text)

def main():
    # Path to the generated APK (Standard Flutter path)
    apk_path = os.path.join("build", "app", "outputs", "flutter-apk", "app-release.apk")
    
    # 1. Build
    build_apk()
    
    # 2. Check if file exists
    if not os.path.exists(apk_path):
        print(f"❌ Error: APK not found at {apk_path}")
        exit(1)
        
    # 3. Create Release
    release_data = create_github_release()
    upload_url = release_data["upload_url"]
    
    # 4. Upload APK
    upload_asset(upload_url, apk_path)
    
    print("\n---------------------------------------------------")
    print("🚀 DEPLOYMENT COMPLETE!")
    print("Send this link to your friends:")
    print(f"https://github.com/{REPO_OWNER}/{REPO_NAME}/releases/latest")
    print("---------------------------------------------------")

if __name__ == "__main__":
    main()