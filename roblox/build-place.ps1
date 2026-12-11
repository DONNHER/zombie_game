param(
	[string]$OutputPath = (Join-Path $PSScriptRoot '../build/Ranger-Outbreak-Roblox.rbxlx')
)

$ErrorActionPreference = 'Stop'
$target = [IO.Path]::GetFullPath($OutputPath)
[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null

$settings = [Xml.XmlWriterSettings]::new()
$settings.Indent = $true
$settings.Encoding = [Text.UTF8Encoding]::new($false)
$settings.OmitXmlDeclaration = $true
$writer = [Xml.XmlWriter]::Create($target, $settings)

function Start-Instance($class, $id, $name, $source) {
	$writer.WriteStartElement('Item')
	$writer.WriteAttributeString('class', $class)
	$writer.WriteAttributeString('referent', $id)
	$writer.WriteStartElement('Properties')
	$writer.WriteStartElement('string')
	$writer.WriteAttributeString('name', 'Name')
	$writer.WriteString($name)
	$writer.WriteEndElement()
	if ($source) {
		$writer.WriteStartElement('ProtectedString')
		$writer.WriteAttributeString('name', 'Source')
		$writer.WriteCData([IO.File]::ReadAllText((Join-Path $PSScriptRoot $source)))
		$writer.WriteEndElement()
	}
	$writer.WriteEndElement()
}

try {
	$writer.WriteStartDocument()
	$writer.WriteStartElement('roblox')
	$writer.WriteAttributeString('version', '4')
	$writer.WriteElementString('External', 'null')
	$writer.WriteElementString('External', 'nil')
	Start-Instance 'Workspace' 'RBX0' 'Workspace'
	$writer.WriteEndElement()
	Start-Instance 'ServerScriptService' 'RBX1' 'ServerScriptService'
	Start-Instance 'ModuleScript' 'RBX2' 'Arena' 'Arena.luau'
	$writer.WriteEndElement()
	Start-Instance 'Script' 'RBX3' 'Survival' 'Survival.server.luau'
	$writer.WriteEndElement()
	$writer.WriteEndElement()
	Start-Instance 'StarterPlayer' 'RBX4' 'StarterPlayer'
	Start-Instance 'StarterPlayerScripts' 'RBX5' 'StarterPlayerScripts'
	Start-Instance 'LocalScript' 'RBX6' 'Hud' 'Hud.client.luau'
	$writer.WriteEndElement()
	$writer.WriteEndElement()
	$writer.WriteEndElement()
	$writer.WriteEndElement()
	$writer.WriteEndDocument()
} finally {
	$writer.Dispose()
}

Write-Output $target
