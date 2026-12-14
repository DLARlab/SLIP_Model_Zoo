function PrintSummary(stageName, branchFiles, started, edgeLabel)
%PRINTSUMMARY Report the columns, speeds, contact rules and elapsed time.
    columns = zeros(size(branchFiles));
    breaksRule = zeros(size(branchFiles));
    speedLow = NaN(size(branchFiles));
    speedHigh = NaN(size(branchFiles));
    labels = strings(size(branchFiles));
    for j = 1:numel(branchFiles)
        saved = load(branchFiles(j), 'results');
        contact = ContactAdmissibility(saved.results);
        labels(j) = FileLeaf(branchFiles(j));
        columns(j) = size(saved.results, 2);
        breaksRule(j) = nnz(~(contact.push & contact.forward & contact.retract));
        speeds = contact.meanSpeed(contact.valid);
        if ~isempty(speeds)
            speedLow(j) = min(speeds);
            speedHigh(j) = max(speeds);
        end
    end
    if nargin == 4
        labels = edgeLabel;
        columns = sum(columns);
        breaksRule = sum(breaksRule);
        speedLow = min(speedLow, [], 'omitnan');
        speedHigh = max(speedHigh, [], 'omitnan');
    end
    summaries = strings(size(labels));
    for j = 1:numel(labels)
        summaries(j) = sprintf('%s | %d columns | mean speed %.6g to %.6g | %d break a contact rule', ...
            labels(j), columns(j), speedLow(j), speedHigh(j), breaksRule(j));
    end
    fprintf('%s | %s | %.1f s\n', stageName, strjoin(summaries, ' / '), toc(started));
end
