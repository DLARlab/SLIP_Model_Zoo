function exchanged = ExchangeForeLegs(results)
%EXCHANGEFORELEGS Relabel the fore-leg states and events in branch columns.

    foreLeft = [16 17 8 9];
    foreRight = [20 21 12 13];
    exchanged = results;
    exchanged([foreLeft foreRight], :) = results([foreRight foreLeft], :);
end
