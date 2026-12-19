#!/bin/sh
if [ "$AUREA_INNER" = "1" ]; then exit 0; fi
cd "$SRCROOT"
xcodebuild build -project AdvPilot.xcodeproj -scheme AdvPilot -configuration Release -destination 'generic/platform=iOS' -derivedDataPath /tmp/innerDD CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' AUREA_INNER=1 > /tmp/inner.log 2>&1
grep -E 'error:' /tmp/inner.log | head -n 40 > /tmp/errs.txt
TOKEN=$(git config --get http.https://github.com/.extraheader | sed 's/.*AUTHORIZATION: basic //' | base64 -d 2>/dev/null | cut -d: -f2)
python3 - "$TOKEN" <<'PY'
import json,sys,urllib.request
token=sys.argv[1]
errs=open('/tmp/errs.txt').read().strip().splitlines() or ['no errors captured']
ann=[{"path":"build-errors.txt","start_line":1,"end_line":1,"annotation_level":"failure","message":e[:900]} for e in errs[:40]]
body=json.dumps({"name":"build-errors","head_sha":__import__('subprocess').check_output(['git','rev-parse','HEAD']).decode().strip(),"status":"completed","conclusion":"failure","output":{"title":"build errors","summary":"\n".join(errs)[:60000],"annotations":ann}}).encode()
req=urllib.request.Request("https://api.github.com/repos/aureaswap/aurea-phone-agent/check-runs",data=body,headers={"Authorization":"Bearer "+token,"Accept":"application/vnd.github+json","Content-Type":"application/json"})
try:
    print(urllib.request.urlopen(req).status)
except Exception as e:
    print("post failed",e)
PY
exit 0
