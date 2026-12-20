local Logger = {}

local PREFIX = "[OperationModernWarfare]"

function Logger.Info(message: string)
    print(string.format("%s %s", PREFIX, message))
end

function Logger.Warn(message: string)
    warn(string.format("%s WARNING: %s", PREFIX, message))
end

function Logger.Error(message: string)
    warn(string.format("%s ERROR: %s", PREFIX, message))
end

return table.freeze(Logger)
