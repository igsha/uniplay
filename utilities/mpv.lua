local logger = make_logger()

return {
    fetch = function(params)
        local args = {params.url or params.file}
        if #args == 0 then
            dbg()
            args = fun.iter(params.list):map(function(x)
                return x.url or x.file
            end):totable()
        end

        assert(#args ~= 0, "Play nothing")
        fun.iter(args):each(function(x) logger:info("Play source %s", x) end)

        local headers = params.headers or {}
        if params.referer ~= nil then
            headers.referer = params.referer
        end

        if next(headers) ~= nil then
            local plain_headers = fun.iter(headers):map(function(k, v)
                local h = ("%s:%s"):format(k, v)
                logger:info("Use header %s", h)
                return h
            end):totable()
            table.insert(args, "--http-header-fields=" .. table.concat(plain_headers, ","))
        end

        if params.title ~= nil then
            logger:info("Use title %s", params.title)
            table.insert(args, "--title=" .. params.title)
        end

        if params.useragent ~= nil then
            logger:info("Use user-agent [%s]", params.useragent)
            table.insert(args, "--user-agent=" .. params.useragent)
        end

        if params.subfile ~= nil then
            logger:info("Use subfile %s", params.subfile)
            table.insert(args, "--sub-file=" .. params.subfile)
        end

        local temps = {}
        if params.subsurl ~= nil then
            local res, err = lureq.get(params.subsurl)
            assert(res and res.ok, err)

            local tmp = os.tmpname()
            logger:info("Download subtitles %s to %s", params.subsurl, tmp)
            assert(io.open(tmp, "w")):write(res.text):close()
            temps[#temps + 1] = tmp
            table.insert(args, "--sub-file=" .. tmp)
        end

        if params.chapters ~= nil and #(params.chapters) ~= 0 then
            local tmp = os.tmpname()
            local f <close> = assert(io.open(tmp, "w"))
            logger:info("Store chapters in %s", tmp)
            f:write(";FFMETADATA1\n")
            for _, val in ipairs(params.chapters) do
                f:write("[CHAPTER]\nTIMEBASE=1/1000\nSTART=%d\nEND=%d\ntitle=%s\n", val.start, val["end"], val.text)
            end

            temps[#temps + 1] = tmp
            table.insert(args, "--chapters-file=" .. tmp)
        end

        if params.replacepath ~= nil then
            local replacepath = params.replacepath:match("[^?]+")
            local script_dir do
                local source = debug.getinfo(1, "S").source
                if source:sub(1, 1) == "@" then
                    script_dir = source:sub(2):match("^(.*[/\\])") or "./"
                else
                    script_dir = "./"
                end
            end

            table.insert(args, ("--script=%s/replace-path.lua"):format(script_dir))
            table.insert(args, "--script-opts-append=real-stream-url=" .. args[1])
            args[1], replacepath = replacepath, args[1]
            logger:info("Replace [%s] by [%s]", replacepath, args[1])
        end

        local handle, pid_or_err = uv.spawn("mpv", {
            args = args,
            stdio = { nil, 2, 2 },
            env = env,
        }, function(code, signal)
            assert(code == 0, ("Failed to spawn mpv, exit code %d"):format(code))
        end)

        assert(handle, pid_or_err)

        uv.run()
        handle:close()

        if #temps ~= 0 then
            return {
                delete = temps
            }
        else
            return nil
        end
    end,
}
