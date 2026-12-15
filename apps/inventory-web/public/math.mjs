export const tasks=[
 ['Sealed cases|Units per case|Loose units|Units left in one opened case','Only include unopened cases in the first field. Count each loose unit once.'],
 ['Opening stock|Received|Sold|Discarded','Use separate transactions for a single item and shift.'],
 ['Physical stock|Allocated|Blocked|Both allocated and blocked','Count stock in both groups only once.'],
 ['Gross grams|Containers|Tare grams per container','Only subtract packaging if the scale has not already done so.'],
 ['Pallets|Cartons per pallet|Additional cartons|Units per carton|Loose units','Exclude extra cartons from the full pallets.'],
 ['Usable grams|Grams per portion','Only complete portions count.'],
 ['Shelf count|Display units outside shelf count|Back stock','Enter zero for display units already included on the shelf.'],
 ['Total units|Units owned by others','Include only other-owned units already in the total.']
]
export function calculate(i,values) {
 if(!tasks[i]||values.length!==tasks[i][0].split('|').length||!values.every(v=>/^\d{1,7}$/.test(v)&&Number(v)<=1000000)) throw Error('Enter every count, including zero. Use whole numbers up to one million.')
 const [a,b,c,d,e]=values.map(Number)
 let total, formula, unit='units'
 switch(i){
 case 0: if(!b||d>=b) throw Error('Check the case size and opened remainder.'); total=a*b+c+d; formula=a+' × '+b+' + '+c+' + '+d; break
 case 1: total=a+b-c-d;formula=a+' + '+b+' − '+c+' − '+d;break
 case 2: if(d>Math.min(b,c)) throw Error('Overlap exceeds one of the groups.');total=a-b-c+d;formula=a+' − '+b+' − '+c+' + '+d;break
 case 3: total=a-b*c;formula=a+' − '+b+' × '+c;unit='g';break
 case 4: if(!b||!d) throw Error('Confirm both package sizes.');total=(a*b+c)*d+e;formula='('+a+' × '+b+' + '+c+') × '+d+' + '+e;break
 case 5: if(!b) throw Error('Confirm grams per portion.');total=Math.floor(a/b);formula=a+' ÷ '+b+' rounded down';unit='portions';break
 case 6: total=a+b+c;formula=a+' + '+b+' + '+c;break
 case 7: total=a-b;formula=a+' − '+b;break
 default: throw Error('Select a calculation.')
 }
 if(!Number.isSafeInteger(total)||total<0) throw Error('Check the counts and units before calculating.')
 return {total,unit,formula}
}
