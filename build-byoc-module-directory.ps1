New-Item AppVeyorBYOC -Type Directory | Out-Null
Copy-Item -Path appveyor-byoc-psm\* -Destination AppVeyorBYOC
New-Item AppVeyorBYOC\scripts -Type Directory | Out-Null
Copy-Item -Path scripts\* -Destination AppVeyorBYOC\scripts -Recurse
New-Item AppVeyorBYOC\hyper-v -Type Directory | Out-Null
Copy-Item -Path hyper-v\* -Destination AppVeyorBYOC\hyper-v -Recurse
New-Item AppVeyorBYOC\http -Type Directory | Out-Null
Copy-Item -Path http\* -Destination AppVeyorBYOC\http -Recurse
Copy-Item -Path AppVeyorBYOC-Common.ps1 -Destination AppVeyorBYOC
Copy-Item -Path Connect-*.ps1 -Destination AppVeyorBYOC
Copy-Item -Path *.json -Destination AppVeyorBYOC
