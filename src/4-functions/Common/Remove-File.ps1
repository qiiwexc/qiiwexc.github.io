function Remove-File {
    param(
        [Parameter(Position = 0, Mandatory)][String]$FilePath,
        [Switch]$Silent
    )

    if (Test-Path -LiteralPath $FilePath) {
        if ($Silent) {
            Remove-Item -LiteralPath $FilePath -Force -ErrorAction Ignore
        } else {
            Remove-Item -LiteralPath $FilePath -Force
        }
    }
}
