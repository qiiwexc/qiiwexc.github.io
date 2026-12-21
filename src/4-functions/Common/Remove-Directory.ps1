function Remove-Directory {
    param(
        [Parameter(Position = 0, Mandatory)][String]$DirectoryPath,
        [Switch]$Silent
    )

    if (Test-Path -LiteralPath $DirectoryPath) {
        if ($Silent) {
            Remove-Item -LiteralPath $DirectoryPath -Recurse -Force -ErrorAction Ignore
        } else {
            Remove-Item -LiteralPath $DirectoryPath -Recurse -Force
        }
    }
}
