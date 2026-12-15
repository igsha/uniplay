local logger = make_logger()
local dbfile = assert(os.getenv("XDG_CACHE_HOME"), "env XDG_CACHE_HOME not set") .. "/uniplay.db"
local max_vars = 900 / 2

local function fzf(list, marks)
    logger:info("List %d values", #list)
    local args = {"-d", "\t",
        table.unpack(marks ~= nil and {"--with-nth=1,2", "--accept-nth=3"} or {"--with-nth=1", "--accept-nth=2"})}
    local stdin = uv.new_pipe(false)
    local stdout = uv.new_pipe(false)
    local handle = assert(uv.spawn("fzf", {
        args = args,
        stdio = { stdin, stdout, 2 },
        env = env,
    }, function(code, signal)
        if code == 130 then
            logger:error("fzf canceled by user")
            return nil
        end
        assert(code == 0, ("Failed to spawn fzf, exit code %d"):format(code))
    end))

    local transformer = marks ~= nil and function(i, val)
        return ("%s\t%s\t%d\n"):format(marks[i] ~= 0 and "(seen)" or "(new)", val, i)
    end or function(i, val)
        return ("%s\t%d\n"):format(val, i)
    end
    local data = fun.enumerate(list):reduce(function(acc, i, val)
        return acc .. transformer(i, val.title)
    end, "")

    stdin:write(data, function(err)
        assert(not err, err)
        stdin:shutdown(function()
            stdin:close()
        end)
    end)

    local index = nil
    stdout:read_start(function(err, data)
        assert(not err, err)
        if data then
            index = tonumber(data)
        else
            stdout:read_stop()
            stdout:close()
        end
    end)

    uv.run()
    handle:close()

    return index
end

local function markfetch(params)
    local tablename = params.title:gsub(";", "")
    logger:info("Find table [%s] from db [%s]", tablename, dbfile)

    local db = assert(sqlite3.open(dbfile))
    local hashkey = params.hashkey or "title"
    local hashes = fun.iter(params.list):map(function(val)
        return val.hash or md5.sumhexa(val[hashkey])
    end):totable()
    local hash_pairs = fun.enumerate(hashes):map(function(i, val)
        return string.format("(%d, '%s')", i, val)
    end)
    local modifiers = {
        create = ("CREATE TABLE IF NOT EXISTS '%s' (hash CHAR(32) PRIMARY KEY);"):format(tablename),
        insert = ("INSERT OR IGNORE INTO '%s' (hash) VALUES (?);"):format(tablename),
        select = ([[WITH input(idx, hash) AS (VALUES %%s)
            SELECT CASE WHEN t.hash IS NOT NULL THEN 1 ELSE 0 END
            FROM input LEFT JOIN '%s' AS t ON t.hash = input.hash ORDER BY input.idx
        ]]):format(tablename),
    }

    assert(db:exec(modifiers.create) == sqlite3.OK, db:errmsg())

    local result = {}
    for i = 1, #hashes, max_vars do
        local values = table.concat(hash_pairs:take(max_vars):totable(), ",")
        local sql = modifiers.select:format(values)
        local stmt = assert(db:prepare(sql), db:errmsg())
        local j = i
        while stmt:step() == sqlite3.ROW do
            result[j] = stmt:get_value(0)
            j = j + 1
        end

        stmt:finalize()
    end

    local idx = fzf(params.list, result)
    if result[idx] == 0 then
        local stmt = assert(db:prepare(modifiers.insert))
        assert(stmt:bind_values(hashes[idx]) == sqlite3.OK, db:errmsg())
        assert(stmt:step() == sqlite3.DONE, db:errmsg())
        stmt:finalize()
        logger:info("Update hash (%s) in [%s]", hashes[idx], tablename)
    end

    db:close()
    return params.list[idx]
end

return {
    fetch = function(params)
        if gparams.mselector then
            return markfetch(params)
        else
            local idx = fzf(params.list)
            return idx ~= nil and params.list[idx] or nil
        end
    end,
}
