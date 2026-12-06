local logger = make_logger()

return {
    fetch = function(params)
        logger:info("List %d values", #(params.list))
        local args = {"-d", "\t", "--with-nth=1", "--accept-nth=2"}
        local stdin = uv.new_pipe(false)
        local stdout = uv.new_pipe(false)
        local handle = assert(uv.spawn("fzf", {
            args = args,
            stdio = { stdin, stdout, 2 },
            env = env,
        }, function(code, signal)
            assert(code == 0, ("Failed to spawn mpv, exit code %d"):format(code))
        end))

        local lst = fun.enumerate(params.list):map(function(i, val)
            return ("%s\t%d"):format(val.title, i)
        end):totable()
        stdin:write(table.concat(lst, "\n") .. "\n", function(err)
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

        logger:debug("Read index %d", index)
        return params.list[index]
    end,
}
