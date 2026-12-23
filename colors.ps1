# Tokyo Night: PowerShell 7 console colors
if ($Host.Name -eq 'ConsoleHost' -and $PSVersionTable.PSVersion -ge [version]'7.2') {
    $PSStyle.FileInfo.Directory = "`e[1;38;2;125;207;255m"

    function prompt {
        "`e[1;38;2;187;154;247mPS `e[38;2;224;175;104m$($PWD.Path)`e[38;2;125;207;255m>`e[0m "
    }

    if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
        Set-PSReadLineOption -Colors @{
            Command   = '#7DCFFF'
            Parameter = '#7AA2F7'
            Variable  = '#BB9AF7'
            String    = '#9ECE6A'
            Number    = '#FF9E64'
            Operator  = '#89DDFF'
            Comment   = '#7982A9'
            Keyword   = '#F7768E'
            Error     = '#FF5555'
        }
    }
}
