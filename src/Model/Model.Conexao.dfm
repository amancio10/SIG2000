object dmConexao: TdmConexao
  OnCreate = DataModuleCreate
  Height = 160
  Width = 420
  object fdConexao: TFDConnection
    Params.Strings = (
      'DriverID=FB'
      'Protocol=TCPIP'
      'Server=localhost'
      'Port=3050'
      'SQLDialect=3'
      'CharacterSet=WIN1252')
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    UpdateOptions.AssignedValues = [uvLockWait]
    UpdateOptions.LockWait = True
    TxOptions.Params.Strings = (
      'lock_timeout=30')
    LoginPrompt = False
    Left = 56
    Top = 40
  end
  object fdDriverFB: TFDPhysFBDriverLink
    Left = 184
    Top = 40
  end
  object fdCursorEspera: TFDGUIxWaitCursor
    Provider = 'Forms'
    Left = 312
    Top = 40
  end
end
